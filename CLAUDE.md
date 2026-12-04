# nixos-configs

A flake managing a small fleet of NixOS machines. Every registered host but
the two Steam machines runs `system.autoUpgrade` against
`github:OptimoSupreme/nixos-configs` main daily or weekly, and gollum and smeagol
move when Justin accepts an update from the System Update tile, so **a merge
to main is a fleet rollout.** The repo is public: nothing in it may be
secret, and no public IPs, passwords, or tokens belong here.

## Layout

- `flake.nix` registers hosts with `mkHost ./hosts/<group>/<name>`. Jovian/Steam
  hosts use `mkHostOn nixpkgs-unstable`; everything else tracks `nixos-26.11`.
  The attribute name must equal `networking.hostName`. Board quirks come
  from the `nixos-hardware` input, imported first under `## Select Modules`
  (see `balrog`).
- `hosts/{workstations,clients,appliances,servers}/<name>/` holds `default.nix`
  plus the unmodified `nixos-generate-config` output as
  `hardware-configuration.nix`. `workstations/` are Justin's desktops and
  laptops; `clients/` are machines he manages for other people. Client hosts
  import `client_environment.nix` and are named `<owner>-<kind>`
  (`jeff-laptop`); Justin's hosts get names of their own. `wormtongue`, the
  work MacBook, is the only aarch64 host: its `hardware-configuration.nix`
  sets the platform and the `apple-silicon` input supplies the Asahi kernel
  and boot chain, so a package a shared module adds must exist for aarch64 or
  be guarded with `isx86_64`.
  Hosts commented out of `flake.nix` are not currently deployed (some may
  have been before); they are debt, not dead. Keep them in mind when
  changing modules they import.
- `hosts/workstation_template.nix` is the menu a new desktop host starts from.
- `modules/` is a set of opt-in modules. `modules/maintenance/` holds one
  module per host, and a host imports exactly one: `daily.nix`
  (pull main daily at 10:00 and stage it for the next boot, weekly GC,
  scrub), `wake.nix` (nothing daily: wake from suspend Sunday 03:00
  to pull, GC and reboot; a host that was off catches up at its next boot,
  without the reboot) or `jovian.nix` (user-driven updates; pulls in the
  `steam-maintenance` flake input). The three stand alone and never import
  each other; what they share is repeated on purpose, so a change to one
  means checking the other two. `low_spec.nix` is for a workstation with a
  slow or missing GPU: it switches off the desktop extras that machine cannot
  afford (Blur my Shell today, and the panel transparency that only looks
  right with it), through a dconf database ahead of the environment keyfiles.
  `workstation_core.nix` is the shared workstation configuration;
  `client_environment.nix` (client machines)
  and `personal_environment.nix` (Justin's) each import it and add their own
  differences. A host imports exactly one of the two environments, never
  `workstation_core.nix` directly. `home_patch.nix` (home apps, the home
  server) and `work_patch.nix` (CAC, Chromium, Slack, Zoom, Azure Virtual
  Desktop) each layer on `personal_environment.nix`; a personal host imports one or both. The work
  dconf keyfile lays the app grid out as two pages, work then home, and GNOME
  shows a page only when something on it is installed, so the same keyfile
  serves work-only and work-plus-home hosts. Appliances and servers import
  neither environment: each is a one-off, so its host file holds everything
  but its maintenance module.
- `home/justin/` is the home-manager configuration for Justin's user. Only
  `personal_environment.nix` wires it in (as a NixOS module, so a rebuild or
  the daily upgrade applies it). Client hosts never get home-manager: their
  user accounts belong to other people.
- `assets/` holds static files modules reference by relative path.
- `installer/` builds the live ISO. `installer/README.md` is the install,
  update, Secure Boot and TPM manual; link to it rather than repeating it.

## Writing Nix

**Section order.** Low level first, ending with the user-facing pieces:
imports, hardware (GPU, firmware, udev quirks), boot, kernel, swap,
networking, timezone and locale, users, environment and services, packages,
host-specific quirks, and `system.stateVersion` last. Within `imports`, `./hardware-configuration.nix`
comes first, then modules under a `## Select Modules` heading.

**Comments.** Each file opens with a `#### Title ####` banner. Each block gets
a short `##` title and nothing more. Add an inline comment only when the
reason a line exists is not obvious from the line itself, and keep it to a few
words. No narrative comments, no restating what the code does.

**Formatting.** nixfmt, via `nix fmt`. Run it on every `.nix` file you touch
except `hardware-configuration.nix`, which stays exactly as generated.

**Fleet rules.**
- A workstation host file holds only what is unique to that machine:
  hardware, hostname, user, GPU, quirks. Anything two workstations would both
  want lives in `modules/`. Appliances and servers are exempt: each is a
  one-off, so the same block in two of them is a coincidence, not a module.
  Leave it repeated.
- Shared modules set defaults with `lib.mkDefault` so a host can override with
  a plain assignment. Do not add custom options until three hosts need to vary
  the same thing.
- Templates and the hosts built from them stay in sync both ways. Editing
  `workstation_template.nix` means checking `nazgul` and `jeff-laptop` for the
  same change; editing a section in a workstation that the template also has
  means checking whether the template should change too.
- Every registered host must still evaluate after a change, not just the one
  being edited.
- home-manager is for Justin's dotfiles only (`home/justin/`): git, gh,
  Codium. Desktop settings stay system-level dconf keyfiles in
  `assets/dconf/`, shared with the client environment. Anything every
  workstation user should have (shell history tuning, fzf) goes in
  `workstation_core.nix`, not home-manager.
- Never hand-edit `hardware-configuration.nix`; regenerate it on the machine.

## Tools that are not on the machine

Nothing beyond coreutils is installed system-wide, and `python3` is not on
`PATH`. Do not fall back to `sed` or `awk` gymnastics when a Python script is
the right tool; get it from nixpkgs instead:

```
nix shell nixpkgs#python3 -c python3 -I script.py
nix shell nixpkgs#python3 -c python3 -I - <<'EOF'
...
EOF
```

The system registry pins `nixpkgs` to the running system's nixpkgs, so this
starts instantly and needs no network. Add packages the same way
(`nixpkgs#python3Packages.pyyaml`, `nixpkgs#jq`). The same goes for any other
tool that is missing.

## Verifying a change

Before reporting a change as done:

1. Parse every touched `.nix` file. `nix-instantiate --parse` catches syntax
   errors and duplicate attributes, which `nix flake check` does not.
2. Evaluate `config.system.build.toplevel.drvPath` for each affected host: the
   host edited, plus every registered host that imports a touched module.
   `nix flake check` alone is shallow (option names only) and is not enough.
3. State what was and was not evaluated in the report.

A change under `home/` is covered by step 2 for the hosts that import
`personal_environment.nix`; there is no separate home-manager check.

If the machine has nix, run these directly. If it does not, use a
`docker.io/nixos/nix` container with the repo mounted and a persistent store
volume, e.g.

```
podman run --rm -v nixstore:/nix --security-opt label=disable \
  -v "$PWD":/work:ro docker.io/nixos/nix \
  nix --extra-experimental-features "nix-command flakes" \
  flake check --no-write-lock-file path:/work
```

Use `path:` rather than `git+file:` so untracked files count.

## Testing on a real host

```
sudo nixos-rebuild test   --flake path:$HOME/git/nixos-configs#<host>   # until reboot
sudo nixos-rebuild switch --flake github:OptimoSupreme/nixos-configs/<branch>#<host>
```

The upgrade pulls main back over a branch deploy, so an unmerged test
reverts itself within a day on a `daily.nix` host and by Sunday on a
`wake.nix` host. gollum and smeagol have no timer and only move
when an update is accepted from the System Update tile, so put them back on
main by hand.

## Git workflow

- Work on a new branch, never on main. Leave the changes uncommitted when the
  work is done and ask Justin whether to commit and whether to open a PR; do
  not commit or push until he says so. Merging is Justin's call because it
  deploys. Open PRs as drafts; CI (`.github/actions/check`, the checks above
  plus `nixfmt --check`) is skipped on drafts and runs once the PR is marked
  ready for review, on every push after that, and on pushes to main.
  `.github/workflows/cache-gollum.yml` and `cache-smeagol.yml` then build
  their host on every push to main and push the result to the binary cache
  `jovian.nix` uses; a host is only offered a commit once its own workflow
  has succeeded for it.
- To-do updates are the exception: a change that only touches `TODO.md` can be
  pushed straight to main, with no branch or PR.
- Conventional Commits: `type(scope): imperative summary`, lowercase, under 72
  characters. Scope is the host or module touched. Types: `feat`, `fix`,
  `refactor`, `docs`, `chore`, `ci`, `revert`. Add a body only when the why is
  not obvious; one logical change per commit.
- Never add Claude attribution lines (`Co-Authored-By`, the "Generated with"
  footer) to a commit or PR, here or anywhere else.
- `hardware-configuration.nix` is committed as generated, because
  `nix flake check` evaluates every registered host.
- Upstream contributions: keep PR descriptions, commit bodies and review replies
  short and to the point. A few lines on the problem, the fix and how it was
  tested; no long generated write-ups. A nixpkgs maintainer asked for this because
  long text slows review.
