{
  fetchFromGitHub,
  rustPlatform,
  lib,
  versionCheckHook,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "disktest";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "mbuesch";
    repo = "disktest";
    tag = "disktest-${finalAttrs.version}";
    hash = "sha256-+mqNNo/0pYECPEQ8B9ly1KGHbwLbdjdoWKmJZPpQvJM=";
  };

  cargoHash = "sha256-SMC8Ch4OFCUBT+QySK2tYIRuS32ufke7zL/eN1Gsnlc=";

  buildAndTestSubdir = "disktest";

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    mainProgram = "disktest";
    description = "Solid State Disk (SSD), USB Stick, SD-Card, Hard Disk (HDD) tester";
    homepage = "https://github.com/mbuesch/disktest";
    license = [
      lib.licenses.mit # or
      lib.licenses.asl20
    ];
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ cilki ];
  };
})
