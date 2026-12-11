{
  lib,
  config,
  pkgs,
  ...
}:
let
  # TODO: re-use module from nixpkgs on next nixos-26.11 bump
  # track: https://nixpkgs-tracker.ocfox.me/?pr=599868
  liberaformsPkg = pkgs.callPackage ./package/package.nix { };
  domain = "forms.ngi.nixos.org";

  stateDir = "/var/lib/liberaforms";
  brandDir = "${stateDir}/uploads/media/brand";
in
{
  imports = [
    ./module
    ./extra-wrapper.nix
  ];

  sops.secrets = {
    "liberaforms/secret-key" = { };
    "liberaforms/crypto-key" = { };
  };

  services.liberaforms = {
    enable = true;
    package = liberaformsPkg;
    secrets = {
      # nix run nixpkgs#openssl -- rand -hex 32
      keyFile = config.sops.secrets."liberaforms/secret-key".path;
      # nix run nixpkgs#openssl -- rand -base64 32 | tr '+/' '-_'
      cryptoFile = config.sops.secrets."liberaforms/crypto-key".path;
    };
    settings = {
      BASE_URL = "https://${domain}";
      ROOT_USER = "ngi@nixos.org";
      DEFAULT_TIMEZONE = "Europe/Amsterdam";
      SECONDS_TO_POST = 5;
    };
  };

  # FIXME: allow brand directory to be writable by service in nixos module
  # Keep this still because declerative config here is better than uploading files from somewhere, logging in as admin
  systemd.services.liberaforms.preStart = lib.mkAfter ''
    install -d -m 0755 "${brandDir}"
    install -m 0644 "${../../../../assets/favicon.ico}" "${brandDir}/favicon.ico"
    install -m 0644 "${../../../../assets/logo.png}" "${brandDir}/logo.png"
  '';

  services.caddy.virtualHosts.${domain}.extraConfig = ''
    header {
      Referrer-Policy "origin-when-cross-origin"
      X-Content-Type-Options "nosniff"
    }

    @notEmbed not path */embed*
    header @notEmbed X-Frame-Options "SAMEORIGIN"

    handle /metrics* {
      respond 404
    }

    handle_path /static/* {
      root * ${liberaformsPkg}/share/liberaforms/liberaforms/static
      file_server
    }

    handle /favicon.ico {
      root * ${brandDir}
      file_server
    }

    handle /logo.png {
      root * ${brandDir}
      file_server
    }

    handle_path /file/media/* {
      root * ${stateDir}/uploads/media
      file_server
    }

    handle {
      request_body {
        max_size 2MB
      }
      reverse_proxy 127.0.0.1:${toString config.services.liberaforms.port}
    }
  '';

  users.groups.liberaforms.members = [
    config.services.caddy.user
  ];
}
