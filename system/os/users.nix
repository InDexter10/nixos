{ pkgs, ... }:

{
  users.mutableUsers = true;

  users.users.dex00 = {
    isNormalUser = true;
    description = "main user";

    extraGroups = [
      "networkmanager"
      "wheel"
    ];

    shell = pkgs.fish;
  };

  users.users.dex11 = {
    isNormalUser = true;
    description = "forClaude";

    extraGroups = [
    ];

    shell = pkgs.fish;
  };
}
