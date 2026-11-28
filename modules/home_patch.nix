#### Home Patch ####

{ lib, ... }:

let
  flatpaks = [
    "com.discordapp.Discord"
    "org.lightning_matrix.Lightning"
    "org.jellyfin.JellyfinDesktop"
    "com.spotify.Client"
    "com.valvesoftware.Steam"
    "com.usebottles.bottles"
    "org.localsend.localsend_app"
    "app.drey.Warp"
    "org.gimp.GIMP"
  ];
in
{
  ## Networking
  networking.firewall.allowedTCPPorts = [ 53317 ]; # LocalSend
  networking.firewall.allowedUDPPorts = [ 53317 ];
  networking.hosts."10.0.1.2" = [ "morgoth" ];

  ## Flatpaks
  environment.etc."flatpak/remotes.d/ladybird.flatpakrepo".source = ../assets/ladybird.flatpakrepo; # not on Flathub
  systemd.services.flatpak-apps.script = ''
    flatpak install --system --noninteractive --assumeyes flathub ${lib.escapeShellArgs flatpaks}
    flatpak install --system --noninteractive --assumeyes ladybird org.ladybird.Ladybird
  '';
}
