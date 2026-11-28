{
  description = "Family GNOME desktop on the HP EliteDesk 705 G4 SFF";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      artcraftPkgs = pkgs.callPackage ./modules/artcraft-apps.nix { };
    in
    {
      packages.${system} = {
        antigravity = pkgs.callPackage ./modules/antigravity-hub.nix { };
        codex = pkgs.callPackage ./modules/codex.nix { };
        take-screenshot = pkgs.callPackage ./modules/take-screenshot.nix { };
        artcraft-suite = (pkgs.callPackage ./modules/artcraft-apps.nix {
          extraFonts = self.nixosConfigurations.nixos.config.fonts.packages;
        }).artcraft-suite;
      };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./configuration.nix
          ./modules/arabic-fonts.nix
          ./cachix.nix
          ./blocky.nix
          ./noha-zsh
        ];
      };
    };
}
