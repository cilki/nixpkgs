{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, pkg-config
, nix-update-script, git, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cibox";
  version = "0.0.1";

  src = fetchFromGitHub {
    owner = "fossable";
    repo = "cibox";
    rev = "4c8d00690ff020e4133e6adf2a67841851a38c6a";
    hash = "sha256-9kBFG1Yj/57rypOlN2x0EvTceH8cXpwJUPFl8YsdLO8=";
  };

  cargoHash = "sha256-TB8JLSHvQ0TR3TXxSyJbvgKHpxf3Mj1tWfkJI/u/kcE=";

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
