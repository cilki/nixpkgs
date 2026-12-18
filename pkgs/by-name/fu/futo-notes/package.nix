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
  version = "2.0.8";

  src = fetchFromGitLab {
    domain = "gitlab.futo.org";
    owner = "futo-notes";
    repo = "futo-notes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-kgdmvAEFMRj3+p+/zlcoTx8C4Oj9OumLnLCCfLxgtmc=";
  };

  cargoHash = "sha256-c5WAO468QaRhwRqRFCbY5OMkOdMk5FaNy3AHUm+P4K8=";

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_12;
    fetcherVersion = 5;
    hash = "sha256-sav2v74eNu2aGtZZWBI59uD+huu+oov2WfF7HP6er6o=";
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

  # These hold the autosave timer through EditorHostState::hold_saves, which
  # only exists with debug assertions; upstream never runs them in release
  checkFlags = map (t: "--skip=editor_host::tests::${t}") [
    "a_failed_timer_save_is_a_stamped_outcome"
    "a_rename_the_watcher_saw_is_reported_and_the_next_save_writes_there"
    "a_switch_opens_the_next_note_before_it_releases_the_previous"
    "a_switch_to_the_attached_note_saves_and_reads_it_back_under_a_new_token"
    "close_saves_accepted_edits_and_reopening_reads_them"
    "outside_changes::a_same_line_outside_edit_parks_and_offers_nothing"
    "outside_changes::a_save_after_an_outside_delete_reports_the_recreation"
    "outside_changes::an_adopted_offer_is_saved_without_a_write"
    "outside_changes::reload_after_a_refused_offer_reads_the_merge"
  ];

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
