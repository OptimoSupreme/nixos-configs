#### My Work MacBook ####

{ inputs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix

    ## Select Modules
    inputs.apple-silicon.nixosModules.default # Asahi kernel, m1n1 and U-Boot, firmware from the ESP, speaker DSP
    ../../../modules/maintenance/daily.nix
    ../../../modules/sleep_then_shutdown.nix
    ../../../modules/firefox.nix
    ../../../modules/personal_environment.nix
    ../../../modules/work_patch.nix
  ];

  ## Apple Silicon (M3 Pro; no GPU driver yet, so the desktop renders on the CPU)
  hardware.asahi.enable = true;

  ## Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false; # U-Boot has no EFI variables

  ## Kernel: linux-asahi, set by the Apple Silicon module
  boot.kernelParams = [ "appledrm.show_notch=1" ]; # use the screen rows beside the notch

  ## Networking
  networking.hostName = "wormtongue";
  networking.networkmanager.wifi.backend = "iwd"; # wpa_supplicant cannot do WPA3 on Broadcom

  ## User Account
  users.users.justin = {
    isNormalUser = true;
    description = "Justin";
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  ## Desktop (ahead of the shared keyfiles, which a later database cannot override)
  programs.dconf.profiles.user.databases = lib.mkOrder 100 [
    {
      settings = {
        # Blur my Shell off until the M3 Pro has a GPU driver (TODO.md)
        "org/gnome/shell".disabled-extensions = [ "blur-my-shell@aunetx" ];
        # Panel as tall as the notch, clock out from under it
        "org/gnome/shell/extensions/dash-to-panel" = {
          panel-sizes = ''{"0":32}'';
          # the shared keyfile's value with dateMenu moved from centerMonitor to stackedBR
          panel-element-positions = ''{"0":[{"element":"showAppsButton","visible":true,"position":"stackedTL"},{"element":"activitiesButton","visible":false,"position":"stackedTL"},{"element":"leftBox","visible":true,"position":"stackedTL"},{"element":"taskbar","visible":true,"position":"stackedTL"},{"element":"centerBox","visible":true,"position":"stackedBR"},{"element":"dateMenu","visible":true,"position":"stackedBR"},{"element":"rightBox","visible":true,"position":"stackedBR"},{"element":"systemMenu","visible":true,"position":"stackedBR"},{"element":"desktopButton","visible":false,"position":"stackedBR"}]}'';
        };
      };
    }
  ];

  ## Work Git Identity
  home-manager.users.justin.programs.git.settings.user.email = "justin.ward@elastic.co";

  system.stateVersion = "26.11";
}
