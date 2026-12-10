{
  lib,
  rustPlatform,
  fetchFromGitHub,
  aws-lc,
  pkg-config,
  sqlite,
  bash,
  coreutils,
  diffutils,
  gawk,
  which,
  gnugrep,
  gnused,
  findutils,
  git,
  openssh,
  jq,
  curl,
  ripgrep,
  util-linux,
  tea,
  gh,
  glab,
  opencode,
  codegraph,
  cargo,
  rustc,
  clippy,
  rustfmt,
  gcc,
  gnumake,
  python3,
  hyperfine,
  rtk,
}:

rustPlatform.buildRustPackage {
  pname = "codemine";
  version = "0.3.0";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "codemine";
    rev = "d75f20bd0f1abab6cf1a4e7a9edc154570ea7217";
    hash = "sha256-Ho0nqnqD92KWRWBipO0m/FVhJK4rSuSi9qBLdH21ZOQ=";
  };

  cargoHash = "sha256-5usvrlpgsICIEHWK6aphvcsd3kdmTzGt8Z5KBYCuiM4=";

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [
    aws-lc
    sqlite
  ];

  nativeCheckInputs = [ git ];

  # Tools available to the agent at runtime, used by the NixOS module.
  # Keep in sync with upstream's nix/runtime.nix when bumping `rev`
  # (cliproxyapi is omitted: the module expects services.cliproxyapi).
  passthru.runtimeDeps = [
    bash
    coreutils
    diffutils
    gawk
    which
    gnugrep
    gnused
    findutils
    git
    openssh
    jq
    curl
    ripgrep
    util-linux
    tea
    gh
    glab
    opencode
    codegraph
    cargo
    rustc
    clippy
    rustfmt
    gcc
    gnumake
    python3
    hyperfine
    rtk
  ];

  meta = {
    description = "Turn AI agents into code-mining bots";
    homepage = "https://github.com/cilki/codemine";
    license = lib.licenses.unlicense;
    maintainers = with lib.maintainers; [ cilki ];
    mainProgram = "codemine";
    platforms = lib.platforms.linux;
  };
}
