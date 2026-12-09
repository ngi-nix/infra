{
  self,
  lib,
  ...
}:
# After provisioning Goupile, visit `https://forms.ngi.nixos.org/admin/`
# to create the first root user before leaving the admin panel unauthenticated.
let
  goupilePort = 8181;
in
{
  perSystem =
    { pkgs, ... }:
    {
      forge.pkgs.goupile.enable = true;
      forge.apps.goupile = {
        enable = true;
        description = lib.mkForce "Custom goupile service configuration.";
        parameters.port.value = lib.mkForce goupilePort;
        services.components.goupile.process = {
          argv = lib.mkForce [
            "-C"
            "${pkgs.writeText "goupile.ini" ''
              [Data]
              RootDirectory = /var/lib/goupile
              DatabaseFile = goupile.db
              ArchiveDirectory = archives
              UseSnapshots = On

              [HTTP]
              SocketType = Dual
              Port = ${toString goupilePort}
              ClientAddress = X-Forwarded-For
            ''}"
            "--bind"
            "127.0.0.1"
          ];
        };
        test.services.script = lib.mkForce ''
          curl="curl --retry 5 --retry-max-time 120 --retry-all-errors"

          $curl --location -H "X-Forwarded-For: 127.0.0.1" localhost:${toString goupilePort} | grep "Goupile" >/dev/null
        '';
      };
    };

  flake.nixosModules.goupile = {
    imports = [
      self.packages.x86_64-linux.apps.goupile.nixosModules.default
    ];

    services.caddy.virtualHosts."forms.ngi.nixos.org" = {
      extraConfig = ''
        reverse_proxy 127.0.0.1:${toString goupilePort}
      '';
    };
  };
}
