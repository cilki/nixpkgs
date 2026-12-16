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
  attest,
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
  version = "0.4.0";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "codemine";
    rev = "052e8b0a2f48b22d33e973a9470591394a399819";
    hash = "sha256-J1t9mPEeg2j8nQ463oSSC1+PRtbDlrJhIcUTT/zyfAg=";
  };

  cargoHash = "sha256-rcsUP8DreYduUaNk5K1120shVXpTQ+/8T7/ukkNYmAU=";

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
    attest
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
