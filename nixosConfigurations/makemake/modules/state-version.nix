{ lib, pkgs, ... }:
{
  system.stateVersion = lib.mkDefault "26.05";

  # TODO: switch to NixOS 26.11's new default: v18
  services.postgresql.package = pkgs.postgresql_14;
}
