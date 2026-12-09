{
  inputs,
  self,
  withSystem,
}:
let
  system = "x86_64-linux";
in
inputs.nixpkgs.lib.nixosSystem {
  inherit system;

  modules = [
    # Setup both a master and a worker buildbot instance in this host
    inputs.buildbot-nix.nixosModules.buildbot-master
    inputs.buildbot-nix.nixosModules.buildbot-worker
    inputs.nixbot.nixosModules.nixbot
    inputs.sops-nix.nixosModules.default
    self.nixosModules.offen
    self.nixosModules.goupile
    ./configuration.nix
    { nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ]; }
  ];

  specialArgs = {
    inputs' = withSystem system ({ inputs', ... }: inputs');
  };
}
