{
  fetchFromGitHub,
  rustPlatform,
  lib,
  libgit2,
  aws-lc,
  versionCheckHook,
  pkg-config,
  makeBinaryWrapper,
  util-linux,
  e2fsprogs,
  ntfs3g,
  zstd,
  openssl,
  udev,
  fontconfig,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxcb,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "goldboot";
  version = "0.0.10-unstable-2026-12-31";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "goldboot";
    rev = "d0ed45b0c44ac2ca5aeaff8ec1e2feed3b01716a";
    hash = "sha256-3666YhQgghBYKdyBlgr3F+dd6C4UGSrFgEuXBfNj//I=";
  };

  cargoHash = "sha256-LrWa/n1i7HQlHrw9UoyTqBm61uzoAckn3EA4bdRKPIw=";

  buildAndTestSubdir = "goldboot";

  nativeBuildInputs = [
    pkg-config
    makeBinaryWrapper
  ];
  buildInputs = [
    libgit2
    # aws-lc-sys, via rustls
    aws-lc
    zstd
    openssl
    # libudev-sys, via block-utils
    udev
    # Slint finds fonts with fontconfig
    fontconfig
  ];

  # Slint's winit backend dlopens its windowing libraries. Only binaries built
  # with it get them, so the UKI build (linuxkms backend) stays lean.
  postFixup = ''
    if grep -q libwayland-client $out/bin/goldboot; then
      patchelf --add-rpath ${
        lib.makeLibraryPath [
          wayland
          libxkbcommon
          libx11
          libxcursor
          libxi
          libxcb
        ]
      } $out/bin/goldboot
    fi
  ''
  # Deploying grows the trailing partition's filesystem with these. The UKI
  # build links them into its initramfs instead, so it skips the wrapper.
  # ntfsresize is in sbin/ (a symlink to bin/ in older ntfs3g packages).
  + lib.optionalString (!lib.elem "uki" (finalAttrs.cargoBuildFlags or [ ])) ''
    wrapProgram $out/bin/goldboot \
      --suffix PATH : ${
        lib.makeBinPath [
          util-linux
          e2fsprogs
        ]
      }:${ntfs3g}/sbin
  '';

  # Tests require networking, so skip them for now
  doCheck = false;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  # The binary reports the version in Cargo.toml, which is still the last
  # release; drop this once the pin moves back to a tag.
  preVersionCheck = "export version=0.0.10";

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    mainProgram = "goldboot";
    description = "Immutable infrastructure for the desktop";
    homepage = "https://github.com/cilki/goldboot";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
