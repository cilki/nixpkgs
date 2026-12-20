{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeBinaryWrapper,
  udev,
  alsa-lib,
  fontconfig,
  libxkbcommon,
  vulkan-loader,
  wayland,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libGL,
  versionCheckHook,
  nix-update-script,
}:

let
  # Libraries Bevy (winit / wgpu) loads at runtime via dlopen. They can't be
  # added to the binary's rpath because the patchelf setup hook shrinks away
  # rpath entries that no DT_NEEDED entry refers to, so hand them to the binary
  # through LD_LIBRARY_PATH instead.
  runtimeLibs = [
    vulkan-loader
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxi
    libxrandr
    libGL
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "gesso";
  version = "0.0.1";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "gesso";
    rev = "4c80767ede0e5a9235b209c37557dc1e3b41770f";
    hash = "sha256-VO3suzqLisAHpk3rNnOcZpBydugGcaATJ4AG1qJDa70=";
  };

  cargoHash = "sha256-/5RG3aeCAZQOhuCPSzd6c/EnY3b5EKj/NxhFaP8+Hbw=";

  nativeBuildInputs = [
    pkg-config
    makeBinaryWrapper
  ];

  buildInputs = [
    udev
    alsa-lib
    # `system_font_discovery`: fontique finds the installed fonts through it
    fontconfig
  ]
  ++ runtimeLibs;

  postInstall = ''
    wrapProgram $out/bin/gesso \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    mainProgram = "gesso";
    description = "Visualize virtual systems as a 2D graph";
    homepage = "https://github.com/fossable/gesso";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
