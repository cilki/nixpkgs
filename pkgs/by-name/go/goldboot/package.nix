{
  fetchFromGitHub,
  rustPlatform,
  lib,
  libgit2,
  versionCheckHook,
  pkg-config,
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
  version = "0.0.10-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "goldboot";
    rev = "481d2aae4653806815b8a76f789ef0e3f89b746b";
    hash = "sha256-9a4vOPFThsMcSMFg0SFW1SCX5RAIdBY/mItRnq+I4Nc=";
  };

  cargoHash = "sha256-5skyM1b0tn8+H8WqKZXyM58XGl9k5Aq3WabCKErEa5A=";

  buildAndTestSubdir = "goldboot";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    libgit2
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
