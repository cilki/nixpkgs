{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, nix-update-script, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "attest";
  version = "0.6.0";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "attest";
    rev = "afdac7223dc48e0544b289d28f95d40f72f121c9";
    hash = "sha256-4Y5GTzIG4vO3EbCQo38prHnb1xBW0GEh9iqjO8JeElE=";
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
