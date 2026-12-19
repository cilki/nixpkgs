{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, pkg-config
, nix-update-script, git, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cibox";
  version = "0.0.1";

  src = fetchFromGitHub {
    owner = "fossable";
    repo = "cibox";
    rev = "3b2afdcf12224e72ca37acecf24ee3dcfa2dc26b";
    hash = "sha256-sGGjVI6N7Ujs65f36L0aJy1ZpX3BKkX5ErNTaqFQpFs=";
  };

  cargoHash = "sha256-Bb9Ymnbmzivr1B62NrWdb5rvM3hWGvEyYLWFXj2zFZY=";

  nativeBuildInputs = [ pkg-config ];

  nativeCheckInputs = [ git ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    mainProgram = "cibox";
    description = "Control your CI/CD";
    homepage = "https://github.com/fossable/cibox";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
