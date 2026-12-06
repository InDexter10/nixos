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
    }:
    let
      system = "x86_64-linux";

      # Unstable'dan yalnizca bu unfree paketlere izin verilir; stable'da unfree kapali.
      allowedUnfreeUnstable = [ "claude-code" ];

      overlay-unstable = final: prev: {
        unstable = import nixpkgs-unstable {
          inherit (final.stdenv.hostPlatform) system;
          config.allowUnfreePredicate =
            pkg: builtins.elem (nixpkgs.lib.getName pkg) allowedUnfreeUnstable;
        };
      };
    in
    {
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;

      nixosConfigurations.msi = nixpkgs.lib.nixosSystem {
        modules = [
          {
            nixpkgs.config.allowUnfree = false;
            nixpkgs.overlays = [ overlay-unstable ];
            system.configurationRevision = self.rev or self.dirtyRev or "dirty";
          }
          ./system/default.nix
        ];
      };
    };
}
