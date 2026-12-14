{ fetchFromGitHub, rustPlatform, lib, versionCheckHook, pkg-config
, nix-update-script, git, }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cibox";
  version = "0.0.1";

  src = fetchFromGitHub {
    owner = "fossable";
    repo = "cibox";
    rev = "76a777d3b5900e9e08d9aa6e495aba32ad40640d";
    hash = "sha256-Vi4FkE7yle5GTaBAImJdOT4VN6I8b1GftYPMsn4yDko=";
  };

  cargoHash = "sha256-YwNjYao5w8+xZNJ5/I64OXhEH8JZ9MN/fgJI9S9gW78=";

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
