{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, nix-update-script, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "attest";
  version = "0.6.0";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "attest";
    rev = "28e006d51bf033c086520191433d37cb95220320";
    hash = "sha256-OXB+7RCiiD1+sQDiigSlUN/O6I1e0VKuBhMkvy6bVw4=";
  };

  cargoHash = "sha256-c0hMi0Mlk34gqcYZXRy+k3CGpi74o2YL3Fy5vuZWHVQ=";

  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    mainProgram = "attest";
    description = "Dead simple test framework for the age of AI";
    homepage = "https://github.com/fossable/attest";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
