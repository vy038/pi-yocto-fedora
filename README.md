# Signed A/B OTA updates for Raspberry Pi 4 (Yocto + RAUC + U-Boot)

A Yocto 6.0 (Wrynose) image for the Raspberry Pi 4 with A/B root filesystems, signed RAUC update bundles and U-Boot boot counting with automatic rollback. The same flow is rehearsed end to end in QEMU (qemuarm64) with an automated test.

Repo name: Raspberry **Pi** target, **Yocto** build, built from a **Fedora** 44 host inside a container.

Base integration (Pi slot config, partition layout, U-Boot boot script) comes from [meta-rauc-community](https://github.com/rauc/meta-rauc-community). This repo adds the signing setup, a deliberately broken image and bundle for rollback testing, the QEMU harness, the `panic=5` fix for the QEMU boot script, and WiFi/SSH access for a headless board.

## How it works
1. `rauc install` verifies the bundle's CMS signature against the CA baked into the image and checks `compatible`, then writes the inactive slot and puts it first in `BOOT_ORDER` with 3 tries.
2. U-Boot's boot script picks the first slot in `BOOT_ORDER` with tries left, decrements its counter, saves the env and boots it.
3. `rauc-mark-good.service` (at `boot-complete.target`) resets the counter. A slot that panics reboots after 5 s (`panic=5`), burns its tries, and U-Boot falls back to the other slot.

## Results (QEMU, qemuarm64)
From [`phase2.out`](phase2.out), serial log in [`qemu-serial.log`](qemu-serial.log):

| Test | Result |
|---|---|
| Bundle signed by an untrusted CA | rejected, slot state unchanged |
| Good update A to B | installed in 13 s, boots B |
| Bundle whose `/sbin/init` exits | 3 kernel panics on A, U-Boot falls back to B; 48 s from `reboot` to login |

Host-side checks on the Pi artifacts: signature verifies with the dev CA; a re-signed bundle from another CA and a tampered bundle are both rejected; the image carries the right CA, slot config, `panic=5` and boot counters.

## Results (Raspberry Pi 4, real hardware)
Flashed to an SD card, joined WiFi on its own, driven over SSH (root, key or password). Same three tests as QEMU:

| Test | Result |
|---|---|
| Bundle signed by an untrusted CA | `rauc install` fails: `unable to get local issuer certificate` ([screenshot](docs/pi-evil-bundle-rejected.png)) |
| Good update (v2, hostname `pi-v2`) | installs into the inactive slot, reboots into it ([install](docs/pi-good-update-installed.png)) |
| Bundle whose `/sbin/init` exits | installed into slot A, Pi came back on its own as `pi-v2` on slot B with `BOOT_A_LEFT=0`, A marked `bad`, B `good` ([env](docs/pi-bad-bundle-rollback.png), [slot status](docs/pi-slot-status-after-rollback.png)) |

So the Pi firmware, U-Boot boot script, boot counters and `rauc-mark-good` all work on the board, not only in the emulator.

Rollback time on the Pi: 127 s from the end of `rauc install` to SSH answering again, measured with `date` before and after ([screenshot](docs/pi-rollback-timing.png)). That covers the reboot, 3 panics, fallback and the WiFi rejoin, so it is an upper bound (QEMU: 48 s, no WiFi). Tested in both directions (A to B and B to A).

Not measured on hardware: power loss mid-install, and the panics themselves (no serial log during the boot attempts).

Known quirk: each slot has its own `/etc/machine-id`, so after a slot swap the Pi asked for a new DHCP lease and came up on a different address ([screenshot](docs/pi-slot-swap-new-dhcp-address.png)). Fixed by making the DHCP client identify by MAC instead.

## Layout
| Path | What |
|---|---|
| `mkkeys.sh` | dev CA + signing cert (valid from 1970: the Pi has no RTC) |
| `run.sh`, `build.sh` | build in the `crops/poky` container (host is Fedora 44, untested by Yocto) |
| `checks.sh`, `check2.sh`, `info.sh` | host-side signature and image checks |
| `meta-victor/` | Pi layer: broken image/bundle, WiFi + SSH key recipe |
| `meta-victor-qemu/` | QEMU layer: `panic=5` injected into U-Boot script, broken image/bundle |
| `qemu-build.sh`, `evilq.sh` | QEMU build and untrusted-CA bundle |
| `qemu_vm.py`, `phase2.py` | pexpect harness: evil, good and rollback tests |
| `set-secrets.sh`, `rebuild-access.sh` | WiFi/root password hashes into `secrets/` (gitignored), rebuild with access |

## Run
```bash
./mkkeys.sh keys && ./mkkeys.sh evil-keys
./run.sh                                  # Pi image + bundle
podman run ... /workdir/qemu-build.sh     # see run.sh for the container flags
python3 phase2.py                         # QEMU install + rollback test
```
Paths assume the work dir is `/mnt/yocto/work`, mounted at `/workdir` in the container.

## Notes
- Dev keys only: unencrypted private keys, never commit `keys/`. A real product needs an HSM-held key, a CA hierarchy and revocation.
- "Good" only means systemd reached `boot-complete`; a real product gates mark-good on an application health check and adds a hardware watchdog for hangs.
- Build issues hit along the way: kernel full clone dying with `early EOF` (fixed by fetching only the pinned commit), a corrupt upstream tarball caught by its checksum (fetched from the Yocto source mirror instead), and `$` in the root password hash being expanded by `extrausers` (escaped).
