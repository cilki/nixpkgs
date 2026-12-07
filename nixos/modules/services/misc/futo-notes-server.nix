{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.futo-notes-server;
  defaultDataDir = "/var/lib/futo-notes-server";
  useStateDirectory = cfg.dataDir == defaultDataDir;
in
{
  options.services.futo-notes-server = {

    enable = lib.mkEnableOption "FUTO Notes sync server";

    package = lib.mkPackageOption pkgs "futo-notes-server" { };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = defaultDataDir;
      description = ''
        Directory where the server stores its data, including uploaded
        blobs. When left at the default under {file}`/var/lib`, the
        directory is created and owned automatically via systemd's
        `StateDirectory`; if you point it elsewhere, make sure the
        directory exists and is owned by the `futo-notes-server` user.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = ''
        TCP port the server listens on. The server listens on all
        interfaces; upstream provides no option for a bind address, so use
        a firewall or reverse proxy to restrict access.
      '';
    };

    database = {
      createLocally = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Whether a PostgreSQL database should be automatically created and
          configured on the local host. If set to `false`, you need to
          provision a database yourself and set
          {option}`services.futo-notes-server.database.url`.
        '';
      };

      url = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default =
          if cfg.database.createLocally then
            "postgres://futo-notes-server@localhost/futo-notes-server?host=/run/postgresql"
          else
            null;
        defaultText = lib.literalExpression ''
          if config.services.futo-notes-server.database.createLocally then
            "postgres://futo-notes-server@localhost/futo-notes-server?host=/run/postgresql"
          else
            null
        '';
        example = "postgres://futo-notes:password@10.0.0.2:5432/futo-notes";
        description = ''
          Database connection string, passed to the server as
          `DATABASE_URL`. Either a PostgreSQL URL or, with
          {option}`services.futo-notes-server.database.createLocally`
          disabled, an SQLite URL such as
          `sqlite:/var/lib/futo-notes-server/notes.db` (keep it inside
          {option}`services.futo-notes-server.dataDir`, the only directory
          the service may write to). An existing PostgreSQL database can be
          copied to SQLite with
          {command}`futo-notes-server migrate-to-sqlite -to <url>`, which
          reads the source from `DATABASE_URL`.
        '';
      };
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = "/run/keys/futo-notes-server.env";
      description = ''
        File containing secret environment variables in the format of an
        {manpage}`systemd.exec(5)` `EnvironmentFile=`. The server
        authenticates clients with a single password, which must be set
        here as exactly one of `FUTO_NOTES_PASSWORD` (plaintext) or
        `FUTO_NOTES_PASSWORD_HASH` (an scrypt hash, as produced by the
        `hash` command of server versions before 0.7.0; the current server
        verifies such hashes but can no longer generate them).
      '';
    };

    logLevel = lib.mkOption {
      type = lib.types.enum [
        "debug"
        "info"
        "warn"
        "error"
      ];
      default = "info";
      description = "Log verbosity level.";
    };

    extraEnvironment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = lib.literalExpression ''
        {
          COOKIE_SECURE = "false";
          LOG_FORMAT = "json";
        }
      '';
      description = ''
        Additional environment variables passed to the server. See the
        upstream README and `internal/config/config.go` for the supported
        settings.
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open the firewall for the configured port.";
    };

  };

  config = lib.mkIf cfg.enable {

    assertions = [
      {
        assertion = cfg.database.url != null;
        message = "services.futo-notes-server.database.url must be set when services.futo-notes-server.database.createLocally is false";
      }
    ];

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

    users.users.futo-notes-server = {
      isSystemUser = true;
      group = "futo-notes-server";
    };
    users.groups.futo-notes-server = { };

    services.postgresql = lib.mkIf cfg.database.createLocally {
      enable = true;
      ensureDatabases = [ "futo-notes-server" ];
      ensureUsers = [
        {
          name = "futo-notes-server";
          ensureDBOwnership = true;
        }
      ];
    };

    systemd.services.futo-notes-server = {
      description = "FUTO Notes sync server";
      documentation = [ "https://gitlab.futo.org/futo-notes/futo-notes-server" ];
      wantedBy = [ "multi-user.target" ];
      after = [
        "network.target"
      ]
      ++ lib.optionals cfg.database.createLocally [ "postgresql.target" ];
      requires = lib.optionals cfg.database.createLocally [ "postgresql.target" ];

      # Database migrations run automatically at startup.
      environment = {
        PORT = toString cfg.port;
        DATABASE_URL = cfg.database.url;
        BLOB_DIR = "${cfg.dataDir}/blobs";
        LOG_LEVEL = cfg.logLevel;
        AUTH_MODE = "password";
      }
      // cfg.extraEnvironment;

      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        User = "futo-notes-server";
        Group = "futo-notes-server";
        StateDirectory = lib.mkIf useStateDirectory "futo-notes-server";
        StateDirectoryMode = lib.mkIf useStateDirectory "0700";
        ReadWritePaths = lib.mkIf (!useStateDirectory) [ cfg.dataDir ];
        # The server reads a .env file from, and resolves relative SQLite
        # paths against, its working directory.
        WorkingDirectory = cfg.dataDir;
        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;
        Restart = "on-failure";
        RestartSec = 5;

        # Hardening
        CapabilityBoundingSet = [ "" ];
        DeviceAllow = [ "" ];
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        PrivateUsers = true;
        ProcSubset = "pid";
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        ProtectSystem = "strict";
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
        ];
        UMask = "0077";
      };
    };
  };

  meta.maintainers = with lib.maintainers; [ cilki ];
}
