# TODO

Open work on the fleet. Each item says what, why, and how to tell it is done.

## 1. Stop sleep_then_shutdown powering off a plugged-in laptop

`modules/sleep_then_shutdown.nix` powers off 6 hours into any suspend, even
on AC, where there is no battery to save. Better: never power off while
plugged in, and power off 6 hours after being unplugged if still asleep.

See if this can be done without waking the laptop up periodically, since the whole
point is to save battery. Otherwise I think I'd pass.

Done when: the loop is either in the module, working on nazgul and
emily-laptop, or rejected here with the reason.

## 2. Investigate a lighter workstation configuration for low-spec machines

Every workstation gets the full desktop, including extras that cost GPU and
memory a low-spec machine may not have. Idea: move them out of
`modules/workstation_core.nix` into an opt-in `modules/desktop_luxuries.nix`.
Hosts with resources to spare import it; low-spec hosts leave it out.

Candidates to move:

- Blur my Shell: `gnomeExtensions.blur-my-shell`.
- File indexing: localsearch and tinysparql. The GNOME module enables both,
  so leaving out a module is not enough: core has to turn them off and
  `desktop_luxuries.nix` back on. Check what still needs them, since the
  Nautilus search provider is already disabled in dconf but its in-app search
  uses the index.
- Dash to Panel effects: `trans-use-dynamic-opacity` and
  `focus-highlight-dominant`, if they make a measurable difference.

Leave in core: Impatience (shorter animations help a slow machine) and GNOME
Software (nothing else in this repo updates Flatpaks).

To work out:

- dconf arrays replace rather than merge, so the module cannot append to
  `enabled-extensions`. Simplest is to leave the UUID and blur settings in both
  environment keyfiles, if GNOME ignores them with the extension absent. Also
  check the panel is still legible at `trans-panel-opacity=0.5` without blur.
- Existing hosts lose everything moved unless they import the module in the
  same change: balrog, nazgul, saruman, emily-laptop, jeff-laptop, wormtongue
  and `hosts/workstation_template.nix`. `installer/default.nix` needs a
  decision too.
- Update the module list in `CLAUDE.md`.

Done when: idle memory and GPU load are compared with and without the module
on low-spec hardware, and the module is in use or rejected here with the
reason.

## 3. Rename steam-maintenance to jovian-decky-updater

The name should say what it is: a Decky updater for Jovian hosts.
`modules/maintenance/jovian.nix` keeps its name. Everything else moves: the
GitHub repo (`OptimoSupreme/jovian-decky-updater` is free), the code in it
(package, binary, `services.steam-maintenance`, units, `STEAM_MAINTENANCE_*`,
run and state directories, the Decky plugin directory), the flake input, the
two cache workflows, `CLAUDE.md`, and the Cachix cache.

To work out:

- Cachix has no rename, so this means a new cache with a new key, and maybe
  a new `CACHIX_AUTH_TOKEN`. gollum and smeagol read substituters from their
  running config, so switching CI to the new cache in the same commit would
  make their next update build the kernel and Mesa locally. Two PRs: first
  rename the input and service and trust both caches while CI still pushes to
  the old one, then accept the update on both hosts; second, point CI at the
  new cache and drop the old one (a cold CI build).
- The `decky-loader` `preStart` only links the new plugin directory, so the
  old link stays and Decky shows two System Update plugins. Remove the old
  link there.
- The new state directory starts empty: deferrals and snooze reset and the
  check is due at once. Harmless; delete the old directory, no migration.
- GitHub redirects the old repo URL as long as nothing reuses the name.

Done when: nothing in either repo says steam-maintenance, gollum and smeagol
are updated from the new cache with one System Update plugin, and the old
cache is deleted.

## 4. Replace OnlyOffice, GIMP and FreeCAD with the Craft apps

Move to the Rust "Craft" suite from ArtCraft (https://github.com/storytold)
and drop the apps it replaces, with two app grid folders: one for the office
suite and one for the other creative tools.

- Office folder, for everyone: WordCraft, GridCraft (spreadsheets) and
  DeckCraft (slides) in place of `onlyoffice-desktopeditors` in
  `modules/workstation_core.nix`, so client hosts get it too.
- Creative folder, Justin's machines only: PhotoCraft in place of the GIMP
  Flatpak in `modules/home_patch.nix`, and SolidCraft in place of FreeCAD,
  which no module installs any more.

To work out:

- How to install and update them; undecided. On 2026-12-02 nixpkgs 26.11
  and unstable both had `wordcraft` 0.18.1, `deckcraft` 0.18.1, `gridcraft`
  0.19.1, `photocraft` 0.23.1 and `cadcraft` 0.6.2, and no `solidcraft` or
  launcher. Upstream WordCraft was at 0.19.1, a week old, so nixpkgs was one
  release behind. Watch for a few weeks how far unstable trails upstream and
  whether 26.11 gets the bumps at all; a stable branch usually freezes a
  0.x app. If it does, the choices are the unstable package, upstream's own
  flake or Flatpak if it has one, or the Craft launcher, which updates
  outside Nix. SolidCraft needs one of the last three either way.
- SolidCraft is a community app from Tangency Labs, not part of the
  storytold organisation, which is why it sits apart from the others. The
  suite's own CADCraft does 2D drawings (DXF, DWG); SolidCraft does solids
  (STEP, STL). Decide whether one or both go in.
- Whether the office apps are ready. WordCraft, GridCraft, DeckCraft and
  CADCraft were all listed as in development on 2026-12-02; open real .docx
  and .xlsx files before OnlyOffice goes.
- The folders and positions in all three app grid keyfiles under
  `assets/dconf/`, which name `onlyoffice-desktopeditors.desktop` and
  `org.gimp.GIMP.desktop` today.

Done when: OnlyOffice and GIMP are gone from the modules and keyfiles, the
Craft apps open from their two folders on every registered desktop host, and
anything not yet good enough to switch to is listed here with the reason.

#### Waiting on upstream ####

Items that cannot be finished yet, or that are a heads-up for a future
change. Nothing to do until the named event happens.

## 1. Drop the GNOME 51 metadata patch from Impatience and PiP on Top

NixOS 26.11 ships GNOME 51, and both extensions declare support only up to
GNOME 50, so the shell would refuse to load them. `allowGnome51` in
`modules/workstation_core.nix` rebuilds each with 51 added to
`shell-version`. PiP on Top's own fix is the same one-line metadata change
(merged upstream 2026-11-13, not yet on extensions.gnome.org); Impatience's
is https://github.com/timbertson/gnome-shell-impatience/pull/43, open since
2026-09-26. Release branches rarely get extension updates, so this may wait
for 27.05.

Done when: `gnomeExtensions.impatience` and `gnomeExtensions.pip-on-top` in
`flake.lock`'s nixpkgs both list 51, `allowGnome51` is gone, and every
registered desktop host evaluates.

## 2. Lift the 4-generation cap on measured boot hosts

`secure_boot.nix` sets `boot.lanzaboote.configurationLimit = 4` on measured
boot hosts because the lanzaboote module asserts it. systemd-pcrlock puts
every alternative value for a PCR into one `TPM2_PolicyOR`, which takes at
most 8 digests, and lanzaboote 1.2 covers a bootloader update in the policy,
so PCR 4 holds 2 loader variants times 4 generations. The cap is only on
boot entries; the 5 store generations the maintenance modules keep are
independent and stay as is. Upstream fix: https://github.com/systemd/systemd/pull/43982
(PolicyOR tree) for https://github.com/systemd/systemd/issues/41526, merged
2026-11-03 for v263. The wait is now for a nixpkgs with systemd 263 and a
lanzaboote release that drops the assertion.

Done when: the lanzaboote release in `flake.lock` no longer asserts the
limit, the `configurationLimit` line in `secure_boot.nix` is deleted so
measured hosts fall back to `boot.loader.systemd-boot.configurationLimit`
like every other host, and balrog, nazgul and emily-laptop evaluate.

## 3. Drop gollum's HDMI FRL flag once kernel 7.4 turns it on by default

`hosts/appliances/gollum/default.nix` passes `amdgpu.dcfeaturemask=0x402` so
the RX 6600 can drive the TV at 4K120 over HDMI 2.1 Fixed Rate Link. Linux
7.2 added FRL but left it off because VRR over HDMI was not ready; 7.4 ships
VRR, FreeSync and ALLM and flips FRL on by default, at which point the flag
is redundant (and the mask replaces the driver default rather than adding to
it, so leaving it is a small liability).

- Delete the `amdgpu.dcfeaturemask` line once gollum's
  `linuxPackages_latest` is 7.4 or newer and 4K120 still appears without it.
- At the same time, if the TV connected then supports HDMI 2.1 VRR, turn on
  variable refresh in the Steam display settings and check that gamescope
  reports it active. VRR over HDMI did not exist on amdgpu before 7.4, so
  this has never been tried on gollum.

Done when: the flag is gone, gollum evaluates, and 4K120 (with VRR if the
TV has it) works from a cold boot. Item 6 (the HPO VPG/AFMT kernel patch) is
separate: FRL carried no InfoFrames or audio on this GPU until that patch,
and the flag alone does not fix it.

## 4. Drop the screencast audio extension once GNOME records audio itself

The built-in screen recorder is video only. `modules/workstation_core.nix`
installs `screencast.extra.feature@wissle.me` and both dconf keyfiles enable
it, which adds Desktop
and Mic toggles to the screenshot UI by passing the screencast service a
pipeline with a `pulsesrc` monitor branch. Upstream tracks native audio in
https://gitlab.gnome.org/GNOME/gnome-shell/-/issues/5524, open with no merge
request attached.

Done when: the GNOME release in `flake.lock` records desktop audio from the
screenshot UI on its own, the `screencast-extra-feature` line and the UUID in
`assets/dconf/personal_environment/00-defaults` and
`assets/dconf/client_environment/00-defaults` are gone, and every registered
desktop host evaluates.

## 5. Get the microfetch P/E core fix onto 26.11

microfetch 1.2.0 (on 26.11 and unstable) reports the thread count as the CPU
core count. https://github.com/NotAShelf/microfetch/pull/112 counts P and E
cores instead; it merged 2026-10-30 and ships in v1.2.1 and later. nixpkgs
master is still on 1.2.0, so it needs a bump there first, then a
release-26.11 backport. If the backport is refused, override `microfetch` in
`modules/workstation_core.nix`.

Done when: `microfetch` on the registered desktop hosts prints the core
count, from the stable package with no override.

## 6. Drop gollum's HPO VPG/AFMT kernel patch once upstream has the fix

On DCN 3.0.2 (the RX 6600) amdgpu wires the HDMI FRL stream encoder to the
DIG5 block's packet generator and audio formatter instead of the HPO's own,
so every 4K120 FRL mode reaches the TV as SDR and silent, with the kernel
convinced it sent HDR. Reported as
https://gitlab.freedesktop.org/drm/amd/-/issues/6086 with a fix,
`hosts/appliances/gollum/0001-drm-amd-display-use-the-HPO-VPG-AFMT-instance-on-DCN-3.0.2.patch`,
which `hosts/appliances/gollum/default.nix` applies through
`boot.kernelPatches` and which was confirmed on gollum on 2026-11-03 (HDR10
and audio back at 4K120). Each kernel bump on unstable rebuilds the kernel
on gollum, about 90 minutes, unless the cache-gollum workflow has already
built it. The patch went to amd-gfx on 2026-11-03:
https://lore.kernel.org/amd-gfx/20261103143248.59765-1-jward92@gmail.com/

- Watch the issue and the amd-gfx thread for the patch (or an equivalent
  fix) landing; the `Fixes:` target is 70ed4679c512.
- If a kernel bump makes the patch fail to apply, check
  `dcn302_resource.c`'s `dcn302_hpo_frl_stream_encoder_create()` first: if
  it no longer says `vpg_inst = 5`, upstream fixed it and the patch goes;
  otherwise rebase the header hunk.

Done when: gollum's `linuxPackages_latest` contains the fix, the
`boot.kernelPatches` block and the patch file are deleted, gollum evaluates,
and 4K120 still shows HDR10 with audio.

## 7. Switch the Secret Service to oo7 when the GNOME module does

GNOME 51 and Fedora 45 moved from gnome-keyring to oo7. 26.11 has
`services.oo7`, but the nixpkgs GNOME module still enables gnome-keyring, so
the fleet runs that. Doing it by hand means a change in
`modules/workstation_core.nix` and a keyring migration per user, so wait for
the module.

Done when: the GNOME module in `flake.lock`'s nixpkgs enables oo7, every
desktop host evaluates to it, and each user's keyring has come across.

## 8. Refresh the DoD certificate bundle when a new one is published

`assets/cac/DoD_PKI_bundle.pem` is the v5.14 PKCS#7 bundle (2025-02-19)
minus four certificates that have expired, and v5.14 was still the published
one on 2026-12-02. `DOD DERILITY CA-1` expires 2027-01-20 and `DOD ID CA-63`
2027-04-07, so a newer bundle is due. It is
`unclass-certificates_pkcs7_DoD.zip` on the DoD Cyber Exchange PKI/PKE page.

Done when: the file is regenerated from a bundle newer than v5.14 and
balrog and nazgul evaluate.

## 9. Check for native aarch64 builds of Slack, Zoom and OnlyOffice

`wormtongue` goes without all three because none has an aarch64 build where
the fleet gets it. `modules/work_patch.nix` installs the Slack and Zoom
flatpaks on x86_64 only, and `modules/workstation_core.nix` does the same
for `onlyoffice-desktopeditors`. Until then Slack and Zoom run in the browser
on the Mac. Look again every few months, and at each NixOS release bump:

- Slack and Zoom: `arches` in
  https://flathub.org/api/v2/summary/com.slack.Slack and
  https://flathub.org/api/v2/summary/us.zoom.Zoom lists `aarch64`.
- OnlyOffice: `onlyoffice-desktopeditors.meta.platforms` in nixpkgs includes
  `aarch64-linux`. Flathub already has an aarch64 build, deliberately not
  used: open item 4 replaces the office suite. When it does, drop this point
  and check the replacement builds for aarch64.

Done when: each `isx86_64` guard is removed because the app has a native
build, or the app has left the fleet.

## 10. Turn Blur my Shell back on for wormtongue once the M3 Pro has a GPU driver

The desktop on `wormtongue` renders on the CPU, so
`hosts/workstations/wormtongue/default.nix` imports `modules/low_spec.nix`,
which turns the extension off and makes the panel opaque. Watch the GPU row for the M3 Pro on
https://asahilinux.org/docs/platform/feature-support/m3/ and the Asahi
progress reports.

Done when: the Mac has hardware acceleration (`glxinfo -B` no longer says
llvmpipe) and the `low_spec.nix` import is deleted.
