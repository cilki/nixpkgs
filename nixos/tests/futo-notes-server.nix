{ lib, pkgs, ... }:
let
  password = "correct horse battery staple";
  loginBody = pw: pkgs.writeText "login.json" (builtins.toJSON { password = pw; });
  common = {
    services.futo-notes-server = {
      enable = true;
      environmentFile = pkgs.writeText "futo-notes-server.env" ''
        FUTO_NOTES_PASSWORD=${password}
      '';
    };
  };
in
{
  name = "futo-notes-server";
  meta.maintainers = with lib.maintainers; [ cilki ];

  nodes = {
    postgresql = common;

    sqlite = lib.recursiveUpdate common {
      services.futo-notes-server.database = {
        createLocally = false;
        url = "sqlite:/var/lib/futo-notes-server/notes.db";
      };
    };
  };

  testScript =
    { nodes, ... }:
    let
      port = toString nodes.postgresql.services.futo-notes-server.port;
      url = "http://localhost:${port}";
      login = pw: "curl --silent --fail-with-body --json @${loginBody pw} ${url}/api/auth/password/login";
    in
    ''
      start_all()

      for machine in [postgresql, sqlite]:
          with subtest(f"{machine.name}: server starts and reaches its database"):
              machine.wait_for_unit("futo-notes-server.service")
              machine.wait_for_open_port(${port})
              machine.succeed("curl --fail ${url}/health | grep -F connected")

          with subtest(f"{machine.name}: password login"):
              machine.fail("${login "wrong password"}")
              machine.succeed("${login password} | grep -F token")

      sqlite.succeed("test -s /var/lib/futo-notes-server/notes.db")
    '';
}
