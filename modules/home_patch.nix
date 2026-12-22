#### Home Patch ####

{
  inputs,
  lib,
  pkgs,
  ...
}:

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
  ];

  # 26.11 has 2.25.5, whose icon is blurry; switch to pkgs.wowup-cf once it has 2.26.0
  wowup-cf = pkgs.callPackage "${inputs.nixpkgs-unstable}/pkgs/by-name/wo/wowup-cf/package.nix" { };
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

  ## No update prompts from SolidCraft
  environment.etc."solidcraft/policy.json".text = builtins.toJSON { CheckForUpdates = 0; };

  ## Packages
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "wowup-cf";
  environment.systemPackages =
    with pkgs;
    [
      photocraft
      vectorcraft
      inputs.nixpkgs-unstable.legacyPackages.${stdenv.hostPlatform.system}.solidcraft # not in 26.11 yet; switch to pkgs.solidcraft once it is
    ]
    ++ lib.optionals stdenv.hostPlatform.isx86_64 [ wowup-cf ]; # x86_64 AppImage
}
