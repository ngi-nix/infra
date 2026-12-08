{
  pkgs,
  inputs',
  lib,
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
    buildbot-nix.master = {
      inherit domain;
      enable = true;
      admins = [
        "eljamm"
        "imincik"
        "jfly"
        "phanirithvij"
      ];
      workersFile = secret "workers";
      github = {
        oauthId = "Ov23linNGNKJg5zddrwX";
        oauthSecretFile = secret "github/oauth";
        webhookSecretFile = secret "github/webhook";
        appId = 994441;
        appSecretKeyFile = secret "buildbot.pem";
      };
      useHTTPS = true;
      cachix = {
        enable = true;
        name = "ngi-forge";
        auth.authToken.file = config.sops.secrets."cachix".path;
      };
      showTrace = true;
      # Tuned for github:ngi-nix/forge#checks
      # Explanation: https://github.com/ngi-nix/infra/issues/50#issuecomment-6115460654
      evalWorkerCount = 3;
      evalMaxMemorySize = 8192;
    };

    buildbot-nix.worker = {
      enable = true;
      workerPasswordFile = secret "worker";
    };

    buildbot-nix.packages = {
      # Upstream's buildbot-effects derivation doesn't handle `__structuredAttrs = true`, which became the default after
      # buildbot-nix was abandoned.
      # See <https://github.com/nix-community/buildbot-nix/blob/main/packages/buildbot-effects.nix#L14>
      # and <https://github.com/NixOS/nixpkgs/commit/6b01148e2e976730161c202085951545e40a7cf3>.
      #
      # We intend to move off of buildbot-nix, see <https://github.com/ngi-nix/forge/issues/352>.
      buildbot-effects = inputs'.buildbot-nix.packages.buildbot-effects.overrideAttrs (oldAttrs: {
        makeWrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (lib.makeBinPath [ pkgs.bubblewrap ])
        ];
      });
    };

    caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy localhost:8010

      header {
        Strict-Transport-Security max-age=15552000;
      }
    '';

    nginx.enable = lib.mkForce false;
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
          "github/pat"
          "github/webhook"
          "worker"
        ]
    ))
    // {
      ${sopsPrefix "workers"} = {
        sopsFile = ../../secrets/buildbot-workers.json;
        format = "binary";
      };
      ${sopsPrefix "buildbot.pem"} = {
        sopsFile = ../../secrets/buildbot.pem;
        format = "binary";
      };
    };
}
