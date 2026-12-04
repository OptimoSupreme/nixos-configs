# nixos-configs

One flake for every NixOS machine I run or manage. Each host is a directory,
shared behaviour is a module, and the hosts keep themselves current: every
registered machine pulls this repo's `main` from GitHub daily or weekly and
stages the result for its next boot (the Steam machines update from a tile in
Steam instead). Nothing in here is secret; passwords, WiFi
profiles and per-box data stay on the machines.

## Layout

```
flake.nix        registers hosts; mkHost for nixos-26.11, mkHostOn for another channel
hosts/           one directory per machine: default.nix + hardware-configuration.nix
  HOSTNAMES.md   what the hostnames mean, and the lore behind them
  workstation_template.nix  the menu a new desktop host starts from
  workstations/  my desktops and laptops
  clients/       machines I manage for other people
  appliances/
  servers/
modules/         opt-in modules; workstation_core.nix is the shared workstation
                 configuration, appliances and servers are each one of a kind
home/            home-manager configuration for my user on personal hosts
assets/          dconf keyfiles, Firefox autoconfig, CAC certs, other static files
installer/       the live ISO, and the manual for installing a machine
```

## Using it

- **Install a machine**: build the ISO with `nix build .#installer-iso` and
  follow [installer/README.md](installer/README.md). It covers Calamares,
  handing the machine to the repo, Secure Boot, TPM unlock and updates.
- **Rebuild by hand**:
  `sudo nixos-rebuild switch --flake path:$HOME/git/nixos-configs#<host>`.
  The `path:` prefix avoids git ownership errors and includes untracked files.
- **Test a branch on a machine** before merging:
  `sudo nixos-rebuild test --flake github:OptimoSupreme/nixos-configs/<branch>#<host>`.
  The upgrade pulls `main` back over it within a day, or by Sunday on a
  `wake.nix` host; the Steam hosts have no timer, so put them back on `main`
  by hand.
- **Updates**: `flake.lock` is bumped weekly by a GitHub Action that first
  checks every host still evaluates. Pushes to main and pull requests marked
  ready for review run the same checks plus `nixfmt`.

## Contributing

Conventions for files, comments, modules and commits are in
[CLAUDE.md](CLAUDE.md). The short version: hosts hold only what is unique to
the machine, anything two workstations share becomes a module, and a merge to `main`
is a fleet rollout, so changes go through a pull request.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
