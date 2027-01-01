{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.goldboot-registry;

  hostPlatform = pkgs.stdenv.hostPlatform;

  tftpPort = lib.toInt (lib.last (lib.splitString ":" cfg.pxe.tftpBind));
in
{
  options.services.goldboot-registry = {
    enable = lib.mkEnableOption "the goldboot registry, which builds, stores, and serves goldboot images";

    package = lib.mkPackageOption pkgs "goldboot-registry" { };

    qemuPackage = lib.mkPackageOption pkgs "qemu" {
      example = "qemu_kvm";
      extraDescription = ''
        Builds and test VMs run in QEMU on the registry host. The registry
        also finds UEFI firmware for each architecture through the firmware
        descriptors this package installs, so it must provide the system
        emulators for every architecture you build.
      '';
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.ansible ]";
      description = ''
        Extra packages available to the registry, such as `ansible` for
        configurations that use Ansible steps. QEMU, `swtpm`, and `e2fsprogs`
        are always included.
      '';
    };

    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      example = "0.0.0.0";
      description = ''
        Address to bind the goldboot registry to. The registry speaks plain
        HTTP and performs no authentication, and anyone who can reach it can
        run VMs and (through build pre-steps) commands on this host, so this
        should stay on loopback when the nginx reverse proxy is used.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = "Port to bind the goldboot registry to.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Open the registry port in the firewall. Only useful for direct
        (unproxied) access from other hosts; leave disabled when using
        {option}`services.goldboot-registry.nginx`.
      '';
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/goldboot-registry";
      description = "Directory holding hosted images, the ISO library, and build state.";
    };

    maxUploadSize = lib.mkOption {
      type = lib.types.ints.positive;
      default = 32 * 1024 * 1024 * 1024;
      description = "Maximum allowed PUT body size in bytes.";
    };

    acceleration = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Use KVM acceleration for build and test VMs when available. When
        disabled, VMs always run in (slow) software emulation.
      '';
    };

    firmware = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            code = lib.mkOption {
              type = lib.types.path;
              description = "UEFI firmware CODE image, or a combined CODE+VARS image.";
            };
            vars = lib.mkOption {
              type = lib.types.nullOr lib.types.path;
              default = null;
              description = "UEFI variable store template for split firmware.";
            };
          };
        }
      );
      default = { };
      example = lib.literalExpression ''
        {
          x86_64 = {
            code = "''${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
            vars = "''${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
          };
        }
      '';
      description = ''
        UEFI firmware for build and test VMs, keyed by architecture
        (`x86_64`/`amd64` or `aarch64`/`arm64`). Architectures not listed use
        the firmware found through the QEMU firmware descriptors of
        {option}`services.goldboot-registry.qemuPackage`.
      '';
    };

    uki = {
      enable = lib.mkEnableOption ''
        embedding the goldboot unified kernel image as the chain-loader in
        multiboot images. Without it, the registry looks for
        {file}`goldboot.efi` in {option}`services.goldboot-registry.dataDir`
      '';

      package = lib.mkPackageOption pkgs "goldboot-uki" { };
    };

    pxe = {
      enable = lib.mkEnableOption ''
        PXE netboot: a TFTP server that boots mapped machines straight into
        images hosted by the registry, plus the `/v1/pxe` mapping API.
        TFTP cannot sit behind the nginx reverse proxy, so this exposes an
        unauthenticated surface; keep it on a trusted network segment
      '';

      tftpBind = lib.mkOption {
        type = lib.types.str;
        default = "0.0.0.0:69";
        description = ''
          UDP address and port for the TFTP server. PXE firmware always dials
          port 69.
        '';
      };

      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Open the TFTP port in the firewall.";
      };

      stubs = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = lib.optionalAttrs (hostPlatform.isx86_64 || hostPlatform.isAarch64) {
          ${hostPlatform.parsed.cpu.name} =
            "${config.systemd.package}/lib/systemd/boot/efi/linux${hostPlatform.efiArch}.efi.stub";
        };
        defaultText = lib.literalExpression ''
          with pkgs.stdenv.hostPlatform;
          lib.optionalAttrs (isx86_64 || isAarch64) {
            ''${parsed.cpu.name} = "''${config.systemd.package}/lib/systemd/boot/efi/linux''${efiArch}.efi.stub";
          }
        '';
        description = ''
          systemd-boot EFI stubs used to assemble netboot UKIs, keyed by
          architecture (`x86_64`/`amd64` or `aarch64`/`arm64`).
        '';
      };
    };

    nginx = {
      enable = lib.mkEnableOption ''
        an nginx reverse proxy in front of the registry, handling TLS and
        authentication (the registry itself does neither)
      '';

      hostname = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "registry.example.com";
        description = ''
          Hostname of the nginx virtual host to create. TLS is configured
          through the standard virtual host options, e.g.
          {option}`services.nginx.virtualHosts.<hostname>.enableACME` and
          {option}`services.nginx.virtualHosts.<hostname>.forceSSL`.
        '';
      };

      basicAuthFile = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        example = "/var/lib/secrets/goldboot-registry.htpasswd";
        description = ''
          Path to an htpasswd file used for HTTP Basic Authentication on the
          virtual host. The goldboot client sends Basic Auth credentials for
          the proxy to enforce. The file should live outside the Nix store;
          create entries with `htpasswd -B <file> <username>` from
          `pkgs.apacheHttpd`. Leave as `null` to run an open registry, but
          note that anyone who can reach it can then run builds on this host.
        '';
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.nginx.enable -> cfg.nginx.hostname != null;
        message = "services.goldboot-registry.nginx.enable requires services.goldboot-registry.nginx.hostname";
      }
    ];

    users.users.goldboot-registry = {
      isSystemUser = true;
      group = "goldboot-registry";
      home = cfg.dataDir;
      description = "goldboot image registry";
    };
    users.groups.goldboot-registry = { };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
    networking.firewall.allowedUDPPorts = lib.mkIf (cfg.pxe.enable && cfg.pxe.openFirewall) [
      tftpPort
    ];

    systemd.services.goldboot-registry = {
      description = "goldboot image registry";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      path = [
        cfg.qemuPackage
        pkgs.swtpm
        # Lays out images like the previous one
        pkgs.e2fsprogs
      ]
      ++ cfg.extraPackages;

      serviceConfig = {
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe cfg.package)
            "--bind"
            "${cfg.listenAddress}:${toString cfg.port}"
            "--data-dir"
            cfg.dataDir
            "--max-upload-size"
            (toString cfg.maxUploadSize)
          ]
          ++ lib.optional (!cfg.acceleration) "--no-accel"
          ++ lib.concatLists (
            lib.mapAttrsToList (arch: fw: [
              "--ovmf-path"
              "${arch}=${fw.code}${lib.optionalString (fw.vars != null) ",${fw.vars}"}"
            ]) cfg.firmware
          )
          ++ lib.optionals cfg.uki.enable [
            "--goldboot-efi"
            "${cfg.uki.package}/goldboot.efi"
          ]
          ++ lib.optionals cfg.pxe.enable (
            [
              "--pxe"
              "--tftp-bind"
              cfg.pxe.tftpBind
            ]
            ++ lib.concatLists (
              lib.mapAttrsToList (arch: stub: [
                "--pxe-stub"
                "${arch}=${stub}"
              ]) cfg.pxe.stubs
            )
          )
        );
        User = "goldboot-registry";
        Group = "goldboot-registry";
        # Hardware acceleration for build and test VMs
        SupplementaryGroups = [ "kvm" ];
        StateDirectory = "goldboot-registry";
        StateDirectoryMode = "0750";
        WorkingDirectory = cfg.dataDir;
        AmbientCapabilities = lib.optional cfg.pxe.enable "CAP_NET_BIND_SERVICE";
        CapabilityBoundingSet = if cfg.pxe.enable then [ "CAP_NET_BIND_SERVICE" ] else [ "" ];
        # Hardening. Builds run QEMU, which needs /dev/kvm, writable and
        # executable memory for its TCG JIT, and the @resources syscalls.
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        ProtectProc = "invisible";
        PrivateTmp = true;
        DevicePolicy = "closed";
        DeviceAllow = [ "/dev/kvm rw" ];
        LockPersonality = true;
        RestrictRealtime = true;
        RestrictNamespaces = true;
        RestrictSUIDSGID = true;
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
        ];
        UMask = "0027";
        ReadWritePaths = [ cfg.dataDir ];
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };

    services.nginx = lib.mkIf cfg.nginx.enable {
      enable = lib.mkDefault true;
      virtualHosts.${cfg.nginx.hostname} = {
        basicAuthFile = lib.mkIf (cfg.nginx.basicAuthFile != null) cfg.nginx.basicAuthFile;
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString cfg.port}";
          recommendedProxySettings = true;
          # Test VM consoles are WebSockets
          proxyWebsockets = true;
          extraConfig = ''
            client_max_body_size ${toString cfg.maxUploadSize};
            # Stream uploads straight to the registry instead of spooling
            # multi-gigabyte image pushes to disk first.
            proxy_request_buffering off;
            proxy_read_timeout 1h;
            proxy_send_timeout 1h;
          '';
        };
      };
    };
  };

  meta.maintainers = with lib.maintainers; [ cilki ];
}
