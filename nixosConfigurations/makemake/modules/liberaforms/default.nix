{
  config,
  pkgs,
  ...
}:
let
  # TODO: re-use module from nixpkgs on next nixos-26.11 bump
  # track: https://nixpkgs-tracker.ocfox.me/?pr=599868
  liberaformsPkg = pkgs.callPackage ./package/package.nix { };
  domain = "forms.ngi.nixos.org";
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
      root * /var/lib/liberaforms/uploads/media/brand
      file_server
    }

    handle /logo.png {
      root * /var/lib/liberaforms/uploads/media/brand
      file_server
    }

    handle_path /file/media/* {
      root * /var/lib/liberaforms/uploads/media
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
