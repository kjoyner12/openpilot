# My comma 3 (TICI) sunnypilot restore kit

This repo is a **personal mirror** of the sunnypilot branches my comma 3 runs, plus instructions for getting back to my exact setup after a factory reset. Written 2026-12-05 because I lost the original chat where this was worked out.

> The `release-c3`, `staging-tici` and `staging-c3` branches are **unmodified** copies of [sunnypilot/sunnypilot](https://github.com/sunnypilot/sunnypilot). This `main` branch only holds documentation.

---

## TL;DR: the URL to type during setup

```
installer.comma.ai/kjoyner12/release-c3
```

This installs **sunnypilot 0.9.7.1 (`release-c3`)** from *this* repo, so it still works if sunnypilot removes theirs.

---

## My setup (what "correct" looks like)

| Item | Value |
|---|---|
| Device | comma three (TICI) |
| Software | sunnypilot **0.9.7.1-release**, branch **`release-c3`** |
| Commit | `5ba3d8ea92603fff5edddaf25ee3e679f791f277` |
| AGNOS (OS) | **10.1** |
| Driving model | **North Dakota (April 29, 2024)**, the built-in model (openpilot 0.9.7 default) |
| Updates | **Disabled** (`DisableUpdates=1`) on purpose, so it never moves off this version |

### Why this old version?
In July 2026 I was on sunnypilot **0.10.1 (`staging-tici`)**. openpilot 0.10 introduced a new driving model trained "from a World Model", and its lane centering felt **lazier/worse**. On 2026-07-25 I factory-reset and installed `release-c3` (0.9.7.1) to get the pre-world-model North Dakota model back. I remembered it as "0.9.9", but it is **0.9.7.1**.

**Don't "upgrade" to `staging-tici` / 0.10.x** unless you want the world-model behavior back.

---

## Factory reset → back to this setup

1. **Power:** do it in the car on harness power (or a solid USB-C PD supply). The install downloads a lot.
2. **Network:** have Wi-Fi with internet (a phone hotspot is fine).
3. **Reset:** Settings (gear) → **Device** → **Reset** → confirm twice. It wipes `/data` and reboots into setup. *(This does not change AGNOS.)*
4. **Setup wizard:** connect Wi-Fi → **Custom Software** → enter:
   ```
   installer.comma.ai/kjoyner12/release-c3
   ```
5. If it says **"System OS needs to update (~1GB)"**, let it finish; don't cancel. (It shouldn't be needed if the device is still on AGNOS 10.1.)
6. After first boot: Settings → **Software** should show **0.9.7.1** / `release-c3`.
7. **Turn updates off again** (Settings → Software → disable updates, or set the param below).
8. Make sure the car is recognized, and check that the model shows **North Dakota**.

### Alternate install URLs (same code, different hosts)
| URL | Pulls from |
|---|---|
| `installer.comma.ai/kjoyner12/release-c3` | **this repo** (preferred) |
| `installer.comma.ai/sunnypilot/release-c3` | github.com/sunnypilot/openpilot (redirects to sunnypilot/sunnypilot) |
| `install.sunnypilot.ai/release-c3` | github.com/sunnypilot/sunnypilot |

`install.sunnypilot.ai/<branch>` and `installer.comma.ai/<github-user>/<branch>` accept **any** branch name. They just generate an installer that clones it. The comma installer always clones `https://github.com/<github-user>/openpilot.git`, which is why this repo **must** be named `openpilot` and stay **public**.

---

## SSH access

1. On the device: Settings → **Network** → **Advanced** → enable **SSH**, then **SSH Keys** → add GitHub username `kjoyner12`.
   - The device downloads `github.com/kjoyner12.keys` **once, when you add the username**. If you add a new key to GitHub later, remove and re-add the username on the device.
2. From the PC:
   ```bash
   ssh -i ~/.ssh/comma3_new_ed25519 comma@<device-ip>
   ```
   - `comma3_new_ed25519` has no passphrase. The older `comma_ed25519` key **has a passphrase**, so it fails in non-interactive tools (it looks like "Permission denied (publickey)").

### Quick health check (read-only)
```bash
cat /data/openpilot/common/version.h          # expect "0.9.7.1-release"
cd /data/openpilot && git branch --show-current && git log -1 --oneline   # expect release-c3 / 5ba3d8e
cat /VERSION                                  # expect 10.1 (AGNOS)
cat /data/params/d/DisableUpdates; echo       # expect 1
```

---

## Local patches on top of `release-c3`

A reinstall **wipes these**. Re-apply them afterwards (`patches/release-c3-local-patches.diff`):

| File | Change | Why |
|---|---|---|
| `system/athena/registration.py` | Hide the "Unofficial Hardware" offroad banner (`set_offroad_alert(..., False)`) | Device is end-of-life and permanently unregistered; banner is noise. (Added July 2026.) |
| `selfdrive/controls/lib/events.py` | "Steer Unavailable Below 37 mph" alert: `VisualAlert.steerRequired` → `VisualAlert.none` | Below ~37 mph (60 km/h) this car can't steer. The alert's `steerRequired` tag was sent to the car (LKAS11 `CF_Lkas_SysWarning`) and covered the speedometer on the instrument cluster. The comma screen alert and sound remain; real hands-on-wheel warnings still reach the cluster. (Added 2026-12-06.) |
| `selfdrive/monitoring/helpers.py` | `_DISTRACTED_TIME` **11 → 16** s | Scratching head / touching face set off distracted alerts too fast. Now green 8s, orange 10s, red 16s (was 3/5/11). Detection itself is unchanged. (Added 2026-12-06.) |

Notes:
- Lowering `_FACE_THRESHOLD` does **not** help with face-touch alerts on this version. A fully hidden face drops into the gentler wheel-touch timer (30 s). Quick alerts come from the *distracted* timer, which is what the patch relaxes.
- Originals are saved on the device at `/data/helpers.py.orig` and `/data/events.py.orig`.
- Real low-speed steering (below 37 mph) on this car needs hardware: a "smartMDPS" module. sunnypilot detects it automatically (CAN 0x2AA) and drops the minimum steer speed to 0.

Apply after a reinstall:
```bash
scp -i ~/.ssh/comma3_new_ed25519 patches/release-c3-local-patches.diff comma@<device-ip>:/tmp/
ssh -i ~/.ssh/comma3_new_ed25519 comma@<device-ip> 'cd /data/openpilot && git apply /tmp/release-c3-local-patches.diff && git diff --stat && sudo reboot'
```
Undo: `cd /data/openpilot && git checkout -- selfdrive/controls/lib/events.py selfdrive/monitoring/helpers.py system/athena/registration.py && sudo reboot`

---

## Settings (params) backup & restore

Params are **not** stored in this repo (it's public and they contain device IDs/tokens). Backups are kept privately in my `comma3-backups` folder (PC + NAS).

- **Important:** on the device `/data/params/d` is a **symlink** to `/data/params/d_tmp`. A plain `tar` saves only the symlink (an empty ~125-byte file). Use `-h`.
- Only restore a backup taken **from the same version** (0.9.7.1). The July 2026 backup (`params_backup_20260725_*`) is from **0.10.1** and won't restore cleanly.

```bash
# Backup (run on PC)
ssh -i ~/.ssh/comma3_new_ed25519 comma@<device-ip> 'tar -C / -czhf - data/params/d' > params_backup_$(date +%Y%m%d_%H%M%S)_release-c3.tgz

# Restore (run on PC; device should be offroad / parked). NOTE: untested as of 2026-12-05; check with health-check afterwards
scp -i ~/.ssh/comma3_new_ed25519 params_backup_XXXX_release-c3.tgz comma@<device-ip>:/tmp/p.tgz
ssh -i ~/.ssh/comma3_new_ed25519 comma@<device-ip> 'mkdir -p /tmp/pr && tar -C /tmp/pr -xzf /tmp/p.tgz && cp -a /tmp/pr/data/params/d/. /data/params/d/ && sync && sudo reboot'
```
See `scripts/` for the same commands as files.

---

## AGNOS 10.1 backup

`release-c3` pins AGNOS 10.1 in `system/hardware/tici/agnos.json` (images on comma's CDN `commadist.azureedge.net`). I downloaded and **hash-verified** those exact images and keep them privately (folder `agnos-10.1/` in my backups, with `agnos.json` and `SHA256SUMS`). They are not in this repo because they are comma's files.

- A factory reset does **not** touch AGNOS. These images only matter if the OS gets changed or the device needs a full reflash.
- Full reflash/recovery is done with comma's tool at **flash.comma.ai** (USB, QDL mode). That tool flashes the *current* AGNOS. Afterwards, installing `release-c3` triggers the downgrade to 10.1 from the URLs in `agnos.json`. If comma ever removes those URLs, the saved images are the fallback (that would need hosting them yourself and editing `agnos.json`, which is untested).

---

## Restoring this mirror if GitHub loses it

A full copy is kept privately as a git bundle (`sunnypilot-c3-branches_20261205.bundle`, about 465 MB):
```bash
git clone --mirror sunnypilot-c3-branches_20261205.bundle openpilot.git
cd openpilot.git
git push git@github.com:kjoyner12/openpilot.git release-c3 staging-tici staging-c3
```
(Create an empty public repo named `openpilot` first.)

---

## Changelog of this setup
- **2025-07 → 2026-07:** sunnypilot 0.10.1 `staging-tici`.
- **2026-07-25:** factory reset → `installer.comma.ai/sunnypilot/release-c3` (0.9.7.1, AGNOS 10.1, North Dakota model).
- **2026-12-05:** verified over SSH; created this mirror and restore kit; fresh params + AGNOS 10.1 backups.
- **2026-12-06:** local patches: distracted-alert timer 11 → 16 s; low-speed steer notice kept off the cluster.
