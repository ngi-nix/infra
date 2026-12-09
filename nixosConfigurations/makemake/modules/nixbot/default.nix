{
  config,
  ...
}:
let
  domain = "nixbot.ngi.nixos.org";
  sopsPrefix = suffix: "nixbot/${suffix}";
  secret = key: config.sops.secrets.${sopsPrefix key}.path;
in
{
  services = {
    nixbot = {
      inherit domain;
      enable = true;
      useHTTPS = true;
      nginx.enable = false;
      admins = [
        "github:eljamm"
        "github:imincik"
        "github:jfly"
        "github:phanirithvij"
      ];
      statusContextPrefix = "nixbot";
      github = {
        enable = true;
        oauthId = "Iv23liq6x50vaMs5Argb";
        oauthSecretFile = secret "github/oauth";
        webhookSecretFile = secret "github/webhook";
        appId = 6131644;
        appSecretKeyFile = secret "nixbot.pem";
        topic = null;
      };
      cachix = {
        enable = true;
        name = "ngi-forge";
        auth.authToken.file = config.sops.secrets."cachix".path;
      };
      showTrace = true;
      # Tuned for github:ngi-nix/forge#checks (ngi-nix/infra#50).
      evalWorkerCount = 3;
      evalMaxMemorySize = 8192;
    };

    caddy.virtualHosts = {
      ${domain}.extraConfig = ''
        reverse_proxy localhost:${toString config.services.nixbot.port} {
          flush_interval -1
        }

        header {
          Strict-Transport-Security max-age=15552000;
        }
      '';
      "buildbot.ngi.nixos.org".extraConfig = ''
        redir https://${domain} permanent
      '';
    };
  };

  sops.secrets =
    (builtins.listToAttrs (
      map
        (key: {
          name = sopsPrefix key;
          value = {
            inherit key;
            sopsFile = ../../secrets/nixbot.json;
          };
        })
        [
          "github/oauth"
          "github/webhook"
        ]
    ))
    // {
      ${sopsPrefix "nixbot.pem"} = {
        sopsFile = ../../secrets/nixbot.pem;
        format = "binary";
      };
    };
}
