{
  fetchFromGitHub,
  rustPlatform,
  lib,
  versionCheckHook,
  pkg-config,
  nix-update-script,
  git,
  cacert,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "workset";
  version = "0.4.0";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "workset";
    rev = "f0998ff9c301dad82a354afe55589010620cb65f";
    hash = "sha256-sUbtdpxmw/U+JSgQwsUUNvYBfj5Ss44GWAlByiL/eZU=";
  };

  cargoHash = "sha256-bQwbxkG282lBjJfd2wGpL/VnqvDwWErPxNldzVM2AhQ=";

  nativeBuildInputs = [ pkg-config ];

  nativeCheckInputs = [
    git
    # A test clones over http from a listener on 127.0.0.1. reqwest's
    # platform verifier refuses to build a client at all in a sandbox with
    # no CA bundle ("No CA certificates were loaded from the system").
    cacert
  ];

  # For that same listener
  __darwinAllowLocalNetworking = true;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    mainProgram = "workset";
    description = "Manage git repos with working sets";
    homepage = "https://github.com/cilki/workset";
    license = lib.licenses.unlicense;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
