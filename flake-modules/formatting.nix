{ inputs, ... }:
{
  imports = [
    inputs.treefmt-nix.flakeModule
  ];

  perSystem = { config, pkgs, ... }: {
    treefmt = {
      programs.actionlint.enable = true;
      programs.keep-sorted.enable = true;
      programs.nixfmt.enable = true;
      programs.zizmor.enable = false;

      settings.formatter.editorconfig-checker = {
        command = pkgs.editorconfig-checker;
        includes = [ "*" ];
        priority = 9; # last
      };
    };

    # Workaround for <https://github.com/ngi-nix/infra/issues/145>.
    formatter = config.treefmt.build.wrapper;
  };
}
