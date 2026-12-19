{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, nix-update-script, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "attest";
  version = "0.6.0";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "attest";
    rev = "1909a4c3b0252c8f91096f3b87fcc5a5f9ae1bf3";
    hash = "sha256-n4AXxYo2NvZAlG/8FcMN5uiEmv2JPRUMCwwRRAv2cQM=";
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
