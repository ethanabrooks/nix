{
  description = "Ethan's nix config: macOS laptop + dev VM";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-new.url = "github:nixos/nixpkgs/3e41b24abd260e8f71dbe2f5737d24122f972158";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-new,
      home-manager,
      ...
    }:
    let
      mkHome =
        system: modules:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          inherit modules;
          extraSpecialArgs = {
            pkgs-new = nixpkgs-new.legacyPackages.${system};
          };
        };
    in
    {
      homeConfigurations = {
        # Mac: `update` (home-manager switch --flake ~/.config/home-manager)
        ethan = mkHome "aarch64-darwin" [
          ./common.nix
          ./home.nix
          ./terminal.nix
        ];
        # VM: `update` (home-manager switch --flake ~/.config/home-manager#vm)
        vm = mkHome "x86_64-linux" [
          ./common.nix
          ./vm.nix
        ];
      };
    };
}
