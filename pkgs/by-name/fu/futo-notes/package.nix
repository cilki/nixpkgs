{
  lib,
  rustPlatform,
  fetchFromGitLab,
  fetchPnpmDeps,
  cacert,
  cargo-tauri,
  dbus,
  glib,
  glib-networking,
  gtk3,
  jq,
  libsoup_3,
  lld,
  moreutils,
  nodejs,
  openssl,
  pkg-config,
  pnpmConfigHook,
  pnpm_12,
  wasm-bindgen-cli_0_2_130,
  webkitgtk_4_1,
  wrapGAppsHook3,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "futo-notes";
  version = "2.0.7";

  src = fetchFromGitLab {
    domain = "gitlab.futo.org";
    owner = "futo-notes";
    repo = "futo-notes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-R6DvkGPNI1eSnFkujqErRy7LvdZimw+GVmUgLCckmhc=";
  };

  cargoHash = "sha256-BcoZDqLIDLKxDXHorHk19OWgpj8cvT8TyI9BpRuBKow=";

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_12;
    fetcherVersion = 5;
    hash = "sha256-5JMjhR9bkp9lhEp1kD88pe6UaEKadZfD2eh1pgfuOXY=";
  };

  nativeBuildInputs = [
    cargo-tauri.hook
    jq
    lld
    moreutils
    nodejs
    pkg-config
    pnpmConfigHook
    pnpm_12
    wasm-bindgen-cli_0_2_130
    wrapGAppsHook3
  ];

  buildInputs = [
    dbus
    glib-networking
    gtk3
    libsoup_3
    openssl
    webkitgtk_4_1
  ];

  # - upstream stamps the release version into tauri.conf.json at deploy time
  #   (the in-tree value is a stale placeholder)
  # - the frontend is built in preBuild instead of beforeBuildCommand
  postPatch = ''
    jq '
      .version = "${finalAttrs.version}" |
      del(.build.beforeBuildCommand)
    ' apps/tauri/src-tauri/tauri.conf.json | sponge apps/tauri/src-tauri/tauri.conf.json
  '';

  # scripts/build-editor-wasm.mjs builds two crates for wasm32-unknown-unknown
  # (the rustc here already ships that target) and asks rustup whether the
  # target is installed, so answer it with a stub; it uses $WASM_BINDGEN when
  # it reports the version pinned in Cargo.lock instead of cargo-installing it
  preBuild = ''
    mkdir -p "$TMPDIR/rustup-stub"
    printf '#!/bin/sh\necho wasm32-unknown-unknown\n' > "$TMPDIR/rustup-stub/rustup"
    chmod +x "$TMPDIR/rustup-stub/rustup"
    PATH="$TMPDIR/rustup-stub:$PATH" WASM_BINDGEN=wasm-bindgen pnpm run build
  '';

  # The hosted-sync tests build a rustls client from the system trust store
  nativeCheckInputs = [ cacert ];

  buildAndTestSubdir = "apps/tauri/src-tauri";

  env.OPENSSL_NO_VENDOR = 1;

  # The app shells out to gdbus to monitor the XDG portal color scheme
  preFixup = ''
    gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [ glib ]})
  '';

  # vX.Y.Z-N tags are upstream's internal prereleases
  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version-regex=^v(\\d+\\.\\d+\\.\\d+)$" ];
  };

  meta = {
    description = "Offline-first markdown notes app with optional end-to-end-encrypted sync";
    homepage = "https://gitlab.futo.org/futo-notes/futo-notes";
    # LICENSE.md: FUTO Source First License 1.1-kb
    license = lib.licenses.sfl;
    maintainers = with lib.maintainers; [ cilki ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "futo-notes-tauri";
  };
})
