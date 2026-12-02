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
  version = "0.4.0";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "workset";
    rev = "885eb5481935266904f20d83ad4c89ea1d17cf1d";
    hash = "sha256-6GRuZQH7qE3S5QaO9blDQAuP7yGEkfGtlAtpH0iish0=";
  };

  cargoHash = "sha256-tW+0AyEKgbBPpRXUpWrpgSO1ApabkcZuehndvvQcuu8=";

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
