{ lib, ... }:

{
  programs.fish.enable = true;

  # mkBefore: labwc.nix'teki "exec labwc"tan once calismali ki grafik oturum devralsin.
  programs.fish.loginShellInit = lib.mkBefore "umask 077";
}
