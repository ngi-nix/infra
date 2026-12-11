# TODO migrate this to nixos module in nixpkgs and backport
{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.services.liberaforms;
  stateDir = config.systemd.services.liberaforms.serviceConfig.WorkingDirectory;
  settingsFile = config.systemd.services.liberaforms.environment.ENV_FILE;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      # TODO simplify
      (pkgs.writeShellScriptBin "liberaforms-flask" ''
        set -euo pipefail

        if [ "$(id -u)" -ne 0 ]; then
          echo "Error: run liberaforms-flask as root (e.g. sudo liberaforms-flask ...) to read service secrets." >&2
          exit 1
        fi

        cd ${stateDir}

        export ENV_FILE="${settingsFile}"
        export UPLOADS_DIR="${stateDir}/uploads"
        export PGDATABASE="${cfg.database.name}"
        export PGHOST="${cfg.database.host}"
        export PGUSER="${cfg.database.user}"
        ${lib.optionalString (cfg.database.port != null) ''
          export PGPORT="${toString cfg.database.port}"
        ''}
        export SECRET_KEY="$(<"${cfg.secrets.keyFile}")"
        ${lib.optionalString (cfg.secrets.cryptoFile != null) ''
          export CRYPTO_KEY="$(<"${cfg.secrets.cryptoFile}")"
        ''}
        ${lib.optionalString (cfg.database.passwordFile != null) ''
          export PGPASSWORD="$(<"${cfg.database.passwordFile}")"
        ''}

        exec /run/wrappers/bin/sudo \
          --preserve-env=ENV_FILE,UPLOADS_DIR,PGDATABASE,PGHOST,PGUSER,PGPORT,PGPASSWORD,SECRET_KEY,CRYPTO_KEY \
          -u liberaforms \
          ${lib.getExe' cfg.package "liberaforms-flask"} "$@"
      '')
    ];
  };
}
