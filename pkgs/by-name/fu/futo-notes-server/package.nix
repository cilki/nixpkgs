{
  lib,
  buildGo127Module,
  fetchFromGitLab,
  nix-update-script,
  nixosTests,
}:

buildGo127Module (finalAttrs: {
  pname = "futo-notes-server";
  version = "0.8.1";

  src = fetchFromGitLab {
    domain = "gitlab.futo.org";
    owner = "futo-notes";
    repo = "futo-notes-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-lQNbJPFXF9a6hs2ngLDFCvuY/NiLCy5oMfKf9Hu98xA=";
  };

  vendorHash = "sha256-xIQ9MLzlxQ5CeLoUfAK79clh0VO4sIx/BQGH3pHybvc=";

  # The other commands (api, storage, hosted-keygen, mock-*) belong to
  # upstream's hosted service and its development stack.
  subPackages = [ "cmd/server" ];

  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X main.serverVersion=${finalAttrs.version}"
  ];

  # subPackages would limit the tests to cmd/server; the sync, database and
  # blob logic it serves is tested under internal/. None of these need a
  # database server: SQLite is in-process and the Postgres tests skip.
  checkPhase = ''
    runHook preCheck
    go test -p $NIX_BUILD_CORES ./cmd/server ./internal/...
    runHook postCheck
  '';

  postInstall = ''
    mv $out/bin/server $out/bin/futo-notes-server
  '';

  passthru = {
    tests.nixos = nixosTests.futo-notes-server;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Self-hosted end-to-end-encrypted sync server for FUTO Notes";
    homepage = "https://gitlab.futo.org/futo-notes/futo-notes-server";
    changelog = "https://gitlab.futo.org/futo-notes/futo-notes-server/-/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.sfl;
    maintainers = with lib.maintainers; [ cilki ];
    mainProgram = "futo-notes-server";
  };
})
