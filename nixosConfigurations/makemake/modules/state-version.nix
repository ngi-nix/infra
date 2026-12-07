{
  lib,
  pkgs,
  ...
}:
{
  system.stateVersion = lib.mkDefault "26.05";

  # This is NixOS 26.11's default version of postgres.
  services.postgresql.package = pkgs.postgresql_18;
}
