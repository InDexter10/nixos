{
  description = "Standalone Home-Manager 26.11 configuration for dex11";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.8.0";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-flatpak,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      # claude-code sistem tarafina alindigi icin varsayilan ozgur stable paket seti yeterli.
      # Ileride dex11'e stable unfree gerekirse import nixpkgs + allowUnfreePredicate kullan.
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      formatter.${system} = pkgs.nixfmt;

      homeConfigurations."dex11" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs self; };
        modules = [
          nix-flatpak.homeManagerModules.nix-flatpak
          ./dex11.nix
        ];
      };
    };
}
