{
  fetchFromGitHub,
  rustPlatform,
  lib,
  libgit2,
  versionCheckHook,
  pkg-config,
  nix-update-script,
  git,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "workset";
  version = "0.3.1";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "workset";
    rev = "e8473e75edb9006fe4c1109270bd3aa894c6c629";
    hash = "sha256-J+7O9U+vfN6a8s4Vq70/0BVz8FBxlbmrQyhr38VOnuE=";
  };

  cargoHash = "sha256-y0fokmohH2R907AphLiCkK4e6S0jc968ZILZuOoFJ+k=";

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [ libgit2 ];

  nativeCheckInputs = [ git ];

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
