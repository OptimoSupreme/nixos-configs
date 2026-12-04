#### Low-Spec Desktop ####

{ lib, ... }:

{
  ## dconf (ahead of the environment keyfiles, which a later database cannot override)
  programs.dconf.profiles.user.databases = lib.mkBefore [
    {
      settings = {
        "org/gnome/shell".disabled-extensions = [ "blur-my-shell@aunetx" ];
        # opaque panel: half transparent looks wrong without the blur
        "org/gnome/shell/extensions/dash-to-panel" = {
          trans-panel-opacity = 1.0;
          trans-use-dynamic-opacity = false;
        };
      };
    }
  ];
}
