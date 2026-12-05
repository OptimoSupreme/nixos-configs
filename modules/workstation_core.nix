#### Shared Workstation Configuration ####

{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  smartdNotify = pkgs.writeShellApplication {
    name = "smartd-notify";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      libnotify
      systemd
      util-linux
    ];
    text = ''
      loginctl list-users --no-legend | awk '{ print $2 }' | while read -r user; do
        bus="/run/user/$(id -u "$user")/bus"
        [ -S "$bus" ] || continue
        runuser -u "$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
          notify-send --urgency=critical --app-name=smartd --icon=drive-harddisk \
          "Disk problem: $SMARTD_DEVICESTRING" "$SMARTD_MESSAGE"
      done
    '';
  };
  # allowGnome51 is a workaround: Impatience and PiP on Top list GNOME 50 as their newest
  # shell-version, so GNOME 51 refuses to load them. It adds 51 to metadata.json and changes
  # no code. Drop it once gnomeExtensions.impatience and gnomeExtensions.pip-on-top list 51.
  allowGnome51 =
    extension:
    pkgs.runCommand "${extension.name}-gnome51" { nativeBuildInputs = [ pkgs.jq ]; } ''
      cp -r ${extension} $out
      chmod -R u+w $out
      for metadata in $out/share/gnome-shell/extensions/*/metadata.json; do
        jq '."shell-version" += ["51"]' "$metadata" > metadata.json
        mv metadata.json "$metadata"
      done
    '';
in
{
  imports = [ inputs.nix-index-database.nixosModules.nix-index ];

  ## Hardware
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  ## Boot
  boot = {
    tmp.cleanOnBoot = lib.mkDefault true;
    consoleLogLevel = lib.mkDefault 3;
    kernelParams = [
      "quiet"
      "udev.log_level=3"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];
    plymouth = {
      enable = lib.mkDefault true;
      theme = lib.mkDefault "nixos-bgrt";
      themePackages = [ pkgs.nixos-bgrt-plymouth ];
    };
  };

  ## zramSwap
  zramSwap = {
    enable = lib.mkDefault true;
    memoryMax = lib.mkDefault (8 * 1024 * 1024 * 1024);
    priority = lib.mkDefault 1;
  };

  ## Desktop Services
  services = {
    displayManager.gdm.enable = lib.mkDefault true;
    desktopManager.gnome.enable = lib.mkDefault true;
    ipp-usb.enable = lib.mkDefault true;
    avahi.nssmdns4 = lib.mkDefault true;
    resolved.enable = lib.mkDefault true;
    fwupd.enable = lib.mkDefault true;
    fprintd.enable = lib.mkDefault true;
  };

  ## Disk Health (SMART warnings as desktop notifications)
  services.smartd = {
    enable = lib.mkDefault true;
    notifications.wall.enable = lib.mkDefault false;
    notifications.x11.enable = lib.mkDefault false; # the installer ISO has X enabled
    defaults.autodetected = lib.mkDefault "-a -m <nomailer> -M exec ${lib.getExe smartdNotify}";
  };

  ## Captive Portal Detection
  networking.networkmanager.settings.connectivity = {
    uri = lib.mkDefault "http://nmcheck.gnome.org/check_network_status.txt";
    interval = lib.mkDefault 300;
  };

  ## Desktop Defaults
  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/datetime".automatic-timezone = true;
        "org/gnome/shell".always-show-log-out = true; # hidden by default on single-user machines
        "org/gnome/settings-daemon/plugins/media-keys".custom-keybindings = [
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/resources/"
        ];
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/resources" = {
          name = "Resources";
          command = "resources";
          binding = "<Control><Shift>Escape";
        };
      };
    }
  ];

  ## Out of Memory Killer
  systemd.oomd = {
    enableRootSlice = lib.mkDefault true;
    enableUserSlices = lib.mkDefault true;
  };

  ## Faster Shutdown
  systemd.settings.Manager.DefaultTimeoutStopSec = lib.mkDefault "45s";
  systemd.user.settings.Manager.DefaultTimeoutStopSec = lib.mkDefault "45s";

  ## Wayland for Electron and Chromium apps
  environment.sessionVariables.NIXOS_OZONE_WL = lib.mkDefault "1";

  ## No update prompts from the Craft apps
  environment.sessionVariables.CRAFT_VERSIONS_FILE = lib.mkDefault (
    pkgs.writeText "craft-versions.json" (
      builtins.toJSON {
        # a pinned app skips its own update check
        apps = {
          wordcraft.Pinned = "nixpkgs";
          gridcraft.Pinned = "nixpkgs";
          deckcraft.Pinned = "nixpkgs";
          photocraft.Pinned = "nixpkgs";
          vectorcraft.Pinned = "nixpkgs";
        };
      }
    )
  );

  ## No Discord button in WordCraft
  systemd.user.tmpfiles.rules = [
    ''f %h/.config/wordcraft/ui.json - - - - {"showDiscord":false}''
  ];

  ## SSH installed, started manually
  services.openssh.enable = lib.mkDefault true;
  systemd.services.sshd.wantedBy = lib.mkForce [ ];

  ## Package Removals
  environment.gnome.excludePackages = with pkgs; [
    gnome-tour
    gnome-music
    gnome-maps
    gnome-weather
    gnome-contacts
    gnome-clocks
    gnome-characters
    gnome-font-viewer
    gnome-logs
    gnome-system-monitor
    gnome-connections
    gnome-console
    epiphany
    yelp
    gnome-user-docs
    snapshot
    seahorse
  ];
  environment.extraSetup = "rm -f $out/share/applications/cups.desktop"; # CUPS web UI icon
  documentation.nixos.enable = lib.mkDefault false;

  ## Fonts
  fonts = {
    packages = with pkgs; [
      ubuntu-sans
      nerd-fonts.ubuntu-sans
      noto-fonts
    ];
    fontconfig = {
      defaultFonts = {
        sansSerif = [ "Ubuntu Sans" ];
        serif = [ "Noto Serif" ];
        monospace = [ "UbuntuSansMono Nerd Font Mono" ];
      };
      subpixel.rgba = lib.mkDefault "rgb"; # matches font-antialiasing='rgba' in dconf for non-GTK apps
    };
  };

  ## Packages
  environment.systemPackages = with pkgs; [
    kdePackages.breeze
    microfetch
    unzip
    ptyxis
    sticky-notes
    resources
    gnomeExtensions.appindicator
    gnomeExtensions.blur-my-shell
    gnomeExtensions.caffeine
    gnomeExtensions.dash-to-panel
    (allowGnome51 gnomeExtensions.impatience)
    (allowGnome51 gnomeExtensions.pip-on-top)
    gnomeExtensions.screencast-extra-feature # desktop and mic audio in the built-in screen recorder
    wordcraft
    gridcraft
    deckcraft
  ];

  ## Flatpak with Flathub
  services.flatpak.enable = lib.mkDefault true;
  environment.etc."flatpak/remotes.d/flathub.flatpakrepo".source = ../assets/flathub.flatpakrepo;

  ## Shell Config
  programs = {
    bash = {
      promptInit = lib.mkDefault ''
        if [ "$TERM" != "dumb" ]; then
          PS1='\n\[\e]0;\u@\h\a\]''${SSH_TTY:+\[\e[33m\]\u\[\e[31m\]@\[\e[32m\]\h\[\e[0m\] }\[\e[33m\]\w\[\e[0m\] \[\e[$(($? ? 31 : 32))m\]\$\[\e[0m\] '
        fi
      '';
      interactiveShellInit = ''
        shopt -s histappend
        HISTSIZE=1000
        HISTFILESIZE=1000
        HISTCONTROL=ignoreboth
        PROMPT_COMMAND="history -a''${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
        bind 'set colored-stats on'
        command -v microfetch >/dev/null && microfetch
      '';
    };
    fzf.keybindings = lib.mkDefault true; # Ctrl+R history search
    nix-index-database.comma.enable = lib.mkDefault true; # Command Not Found hint and `,` runner
  };

  ## dconf
  programs.dconf.profiles.gdm.databases = [
    { keyfiles = [ ../assets/dconf/gdm ]; }
  ];
}
