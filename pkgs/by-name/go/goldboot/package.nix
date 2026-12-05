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
    rev = "4b817c08f360d6c4b67f44bc81417da6e8cf2f08";
    hash = "sha256-zF1tgf1b9xG9TzpUzL+J3k0JyJy8WbsgHPI1HhoLtdE=";
  };

  cargoHash = "sha256-5fHx2Loj5rFctW6AkocWTcCEpbRcFY6GlIJCV8+kb+w=";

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
