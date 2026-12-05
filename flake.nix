{
  description = "NixOS 26.11 system configuration for msi workstation";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      # Yalnizca unstable kanalinda ve acikca izinli unfree paketler.
      allowedUnfreeUnstable = [
        "claude-code" # modules/claude-code-managed.nix
      ];

      # unstable kanalini pkgs.unstable.<paket> olarak acar; stable kanal ozgur kalir.
      overlay-unstable = final: prev: {
        unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfreePredicate =
            pkg: builtins.elem (nixpkgs.lib.getName pkg) allowedUnfreeUnstable;
        };
      };
    in
    {
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;

      nixosConfigurations.msi = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs self; };
        modules = [
          {
            # Sistem genelinde stable unfree paket kurulumunu acikca engelle.
            nixpkgs.config.allowUnfree = false;
            nixpkgs.overlays = [ overlay-unstable ];

           
            system.configurationRevision = self.rev or self.dirtyRev or "dirty";
          }
          
          ./system/default.nix

          # default.nix icinden import etmediysen asagidaki satiri ac:
          # ./modules/claude-code-managed.nix
        ];
      };
    };
}
