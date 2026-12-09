{
  inputs,
  self,
}:
inputs.nixpkgs.lib.nixosSystem {
  system = "x86_64-linux";

  modules = [
    inputs.nixbot.nixosModules.nixbot
    inputs.sops-nix.nixosModules.default
    self.nixosModules.offen
    self.nixosModules.goupile
    ./configuration.nix
    { nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ]; }
  ];
}
