{
  goldboot,
  rustPlatform,
  lib,
  versionCheckHook,
  pkg-config,
  openssl,
  aws-lc,
  zstd,
  qemu,
  e2fsprogs,
  cacert,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "goldboot-registry";
  version = "0.0.5-unstable-2026-12-18";

  # Same Cargo workspace as the goldboot client (the registry depends on the
  # goldboot crate), so it shares the client's pin. Update goldboot to update
  # both.
  inherit (goldboot) src cargoDeps;

  buildAndTestSubdir = "goldboot-registry";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    # libssh2-sys, via ssh2
    openssl
    # aws-lc-sys, via rustls
    aws-lc
    zstd
  ];

  doCheck = true;
  nativeCheckInputs = [
    # Tests create qcow2 disks and find UEFI firmware through QEMU's descriptors
    qemu
    # Tests make and check ext4 filesystems
    e2fsprogs
    # reqwest refuses to build a client without CA certificates, even offline
    cacert
  ];
  checkFlags = [
    # examples/nixos/goldboot.ron still writes `name` as a bare string, which
    # only parses once upstream moves to roniker 0.7 (not yet on crates.io).
    # Drop this when the pin moves past that.
    "--skip=builder::steps::tests::parse_example_config_steps"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgram = "${placeholder "out"}/bin/goldboot-registry";
  versionCheckProgramArg = "--version";
  # The binary reports the version in Cargo.toml, which is still the last
  # release; drop this once the pin moves back to a tag.
  preVersionCheck = "export version=0.0.5";

  meta = {
    mainProgram = "goldboot-registry";
    description = "Daemon that builds, stores, and serves goldboot images";
    longDescription = ''
      Builds goldboot images in QEMU virtual machines, stores them, and serves
      them over plain HTTP, optionally netbooting machines into them over
      TFTP. The server performs no TLS termination or authentication itself;
      it is designed to run behind a reverse proxy (see the NixOS option
      services.goldboot-registry.nginx).
    '';
    homepage = "https://github.com/cilki/goldboot";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
