{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  cmake,
  udev,
  openssl,
  aws-lc,
  zstd,
  mold,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "sandpolis-server";
  version = "8.0.0";

  src = fetchFromGitHub {
    owner = "cilki";
    repo = "sandpolis";
    rev = "e0eb22ad37729ef42c3b79e55cdbc8afaae82d37";
    hash = "sha256-Ijb8Z+8d0BoxQ/vANYEKX8Jbl+8nI9IUnaULEEI2bkY=";
  };

  # The workspace takes gesso from a sibling checkout (`path = "../gesso"`), and
  # cargo has to read that manifest to load the workspace at all, whichever
  # instance is being built. Nothing in sandpolis records which gesso commit it
  # goes with except Cargo.lock, which lists the dependencies gesso had at the
  # time. Pin the newest gesso commit that still matches that list: the next
  # one moves gesso to resvg 0.51, which the lock file (resvg 0.50) rejects
  # under `--frozen`.
  gesso = fetchFromGitHub {
    owner = "cilki";
    repo = "gesso";
    rev = "f48de816da4f5edd513eb048f6c0ca84801bebf1";
    hash = "sha256-D0bWTqIqXvRL9ke4DXntx9IgkdR/REKDpoSZ8OU0BIE=";
  };

  # sandpolis-agent and sandpolis-client inherit this along with `src`.
  postUnpack = ''
    cp -r --no-preserve=mode ${finalAttrs.gesso} gesso
  '';

  cargoHash = "sha256-n73ajci2Mt20cIewtcvIvGWyoboIZRizy+m9sQRpbcs=";

  buildAndTestSubdir = "sandpolis";
  buildFeatures = [ "server" ];

  nativeBuildInputs = [
    pkg-config
    cmake
    mold
  ];

  buildInputs = [
    udev
    openssl
    # aws-lc-sys, via rustls
    aws-lc
    zstd
  ];

  # The test suite needs a populated database and network access.
  doCheck = false;

  # All instances are built from the same `sandpolis` crate and install a
  # binary called `sandpolis`; rename it so the three packages don't collide.
  postInstall = ''
    mv $out/bin/sandpolis $out/bin/sandpolis-server
  '';

  meta = {
    description = "Server instance for the Sandpolis virtual estate manager";
    homepage = "https://github.com/fossable/sandpolis";
    license = lib.licenses.unlicense;
    mainProgram = "sandpolis-server";
    maintainers = with lib.maintainers; [ cilki ];
    platforms = lib.platforms.linux;
  };
})
