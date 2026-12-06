{ pkgs, ... }:

{
  users.mutableUsers = true;

  users.users.dex00 = {
    isNormalUser = true;
    uid = 1000;
    description = "main user";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.fish;
  };

  # uid network.nix'teki dex11-egress kuralinda kullanilir.
  users.users.dex11 = {
    isNormalUser = true;
    uid = 1001;
    description = "forClaude";
    extraGroups = [ ];
    shell = pkgs.fish;
  };
}
