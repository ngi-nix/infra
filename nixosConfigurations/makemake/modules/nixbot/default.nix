{
  config,
  ...
}:
let
  domain = "buildbot.ngi.nixos.org";
  sopsPrefix = suffix: "buildbot/${suffix}";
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
      # Preserve existing branch protection check names.
      statusContextPrefix = "buildbot";
      github = {
        enable = true;
        oauthId = "Ov23linNGNKJg5zddrwX";
        oauthSecretFile = secret "github/oauth";
        webhookSecretFile = secret "github/webhook";
        appId = 994441;
        appSecretKeyFile = secret "buildbot.pem";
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

    caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy localhost:${toString config.services.nixbot.port} {
        flush_interval -1
      }

      header {
        Strict-Transport-Security max-age=15552000;
      }
    '';
  };

  sops.secrets =
    (builtins.listToAttrs (
      map
        (key: {
          name = sopsPrefix key;
          value = {
            inherit key;
            sopsFile = ../../secrets/buildbot.json;
          };
        })
        [
          "github/oauth"
          "github/webhook"
        ]
    ))
    // {
      ${sopsPrefix "buildbot.pem"} = {
        sopsFile = ../../secrets/buildbot.pem;
        format = "binary";
      };
    };
}
