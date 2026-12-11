{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.goldboot;
in
{
  options.programs.goldboot = {
    enable = lib.mkEnableOption "goldboot, immutable infrastructure for bare metal";

    package = lib.mkPackageOption pkgs "goldboot" { };

    uki = {
      enable = lib.mkEnableOption ''
        installing the goldboot unified kernel image to
        {file}`/var/lib/goldboot/goldboot.efi`, where `goldboot install`
        looks for it when installing goldboot to the EFI system partition.
        Multiboot images are built by the registry, which is configured
        separately with {option}`services.goldboot-registry.uki.enable`
      '';

      package = lib.mkPackageOption pkgs "goldboot-uki" { };

      installToEsp = lib.mkEnableOption ''
        copying the goldboot unified kernel image to
        {file}`goldboot/goldboot.efi` on the boot partition whenever the boot
        loader is installed, and adding a boot menu entry for it. This is the
        path `goldboot install` writes to, but no firmware boot entry is
        created. Requires {option}`programs.goldboot.uki.enable` and
        {option}`boot.loader.systemd-boot.enable`
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.uki.installToEsp -> cfg.uki.enable;
        message = "programs.goldboot.uki.installToEsp requires programs.goldboot.uki.enable";
      }
      {
        assertion = cfg.uki.installToEsp -> config.boot.loader.systemd-boot.enable;
        message = "programs.goldboot.uki.installToEsp requires boot.loader.systemd-boot.enable";
      }
    ];

    environment.systemPackages = [ cfg.package ];

    systemd.tmpfiles.settings."10-goldboot" = lib.mkIf cfg.uki.enable {
      "/var/lib/goldboot".d = { };
      "/var/lib/goldboot/goldboot.efi"."L+".argument = "${cfg.uki.package}/goldboot.efi";
    };

    boot.loader.systemd-boot = lib.mkIf (cfg.uki.enable && cfg.uki.installToEsp) {
      extraFiles."goldboot/goldboot.efi" = "${cfg.uki.package}/goldboot.efi";
      extraEntries."goldboot.conf" = ''
        title goldboot
        efi /goldboot/goldboot.efi
        sort-key o_goldboot
      '';
    };
  };

  meta.maintainers = with lib.maintainers; [ cilki ];
}
