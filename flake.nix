#### Flake ####

{
  description = "My custom NixOS configurations.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jovian = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    apple-silicon = {
      url = "github:nix-community/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    steam-maintenance = {
      url = "github:OptimoSupreme/steam-maintenance";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nixpkgs-unstable,
      ...
    }:
    let
      mkHostOn =
        pkgs: path:
        pkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [ path ];
        };
      mkHost = mkHostOn nixpkgs;
    in
    {
      nixosConfigurations = {

        ## Workstations
        balrog = mkHost ./hosts/workstations/balrog;
        nazgul = mkHost ./hosts/workstations/nazgul;
        saruman = mkHost ./hosts/workstations/saruman;
        wormtongue = mkHost ./hosts/workstations/wormtongue;

        ## Clients
        emily-laptop = mkHost ./hosts/clients/emily-laptop;
        jeff-laptop = mkHost ./hosts/clients/jeff-laptop;

        ## Appliances
        gollum = mkHostOn nixpkgs-unstable ./hosts/appliances/gollum;
        smeagol = mkHostOn nixpkgs-unstable ./hosts/appliances/smeagol;
        # osse = mkHost ./hosts/appliances/osse; # not deployed yet
        # palantir = mkHost ./hosts/appliances/palantir; # not deployed yet

        ## Servers
        # morgoth = mkHost ./hosts/servers/morgoth; # runs Debian today

        ## Installer
        installer = mkHost ./installer;
      };

      ## `nix build .#installer-iso` -> result/iso/nixos-gnome-*.iso
      packages.x86_64-linux.installer-iso =
        self.nixosConfigurations.installer.config.system.build.isoImage;

      ## `nix fmt`
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
