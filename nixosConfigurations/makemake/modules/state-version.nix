{
  lib,
  pkgs,
  config,
  ...
}:
{
  system.stateVersion = lib.mkDefault "26.05";

  # TODO: upgrade to v18.
  services.postgresql.package = pkgs.postgresql_14;
  environment.systemPackages = [
    (
      let
        newPostgres = pkgs.postgresql_18.withPackages config.services.postgresql.extensions;
        cfg = config.services.postgresql;
      in
      pkgs.writeScriptBin "upgrade-pg-cluster" ''
        set -eux

        systemctl stop postgresql

        export NEWDATA="/var/lib/postgresql/${newPostgres.psqlSchema}"
        export NEWBIN="${newPostgres}/bin"

        export OLDDATA="${cfg.dataDir}"
        export OLDBIN="${cfg.finalPackage}/bin"

        install -d -m 0700 -o postgres -g postgres "$NEWDATA"
        cd "$NEWDATA"
        sudo -u postgres "$NEWBIN/initdb" -D "$NEWDATA" ${lib.escapeShellArgs cfg.initdbArgs}

        sudo -u postgres "$NEWBIN/pg_upgrade" \
          --old-datadir "$OLDDATA" --new-datadir "$NEWDATA" \
          --old-bindir "$OLDBIN" --new-bindir "$NEWBIN" \
          "$@"
      ''
    )
  ];
  # # This is NixOS 26.11's default version of postgres.
  # services.postgresql.package = pkgs.postgresql_18;
}
