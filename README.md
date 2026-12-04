# meta-repro

Experimental Yocto layer that makes Torizon OS 8 (`wrynose`) release builds
**byte-identical**: two independent builds of the same inputs produce the same
images, packages and OSTree commit, bit for bit.

Tested on `verdin-imx8mp`, `intel-corei7-64` and `verdin-am62p` (`torizon-docker`):
clean and cached builds on different hosts gave identical Tezi images, OTA
tarballs, wic images, OSTree commits and every ipk/rpm.

## Cache or no cache: it doesn't matter

The output of a reproducible build does not depend on how it was produced. A
build that reuses an sstate cache and a download directory gives the same bytes
as a build from scratch, so the cache does not need to be trusted.

This is what makes in-toto attestation practical: instead of forcing every
release build to run without cache, a second party (or a second machine) rebuilds
the same inputs and signs its own link. If the products match, a threshold-2
layout verifies. Any tampering in a cache shows up as a hash mismatch.

## How to run a reproducible build

1. Check out a **pinned** manifest (a release tag, not a moving branch) with
   `repo init` / `repo sync`. Every layer must be at the same commit on every
   builder: the layer commit IDs end up in `/usr/etc/buildinfo` inside the image.
2. Set up the build environment as usual, then **remove `use-head-next`** from
   `build/conf/auto.conf` (the tdx `setup-environment` adds it, and it pulls
   moving `AUTOREV` sources).
3. Add this layer (`bitbake-layers add-layer .../meta-repro`) and add this
   line to `build/conf/local.conf`:

   ```
   require conf/repro-release.conf
   ```

   [`conf/repro-release.conf`](conf/repro-release.conf) sets the release
   identity (`TDX_PURPOSE = "Release"`), a fixed `DATETIME`, the image class,
   the SDE guard, the x86 wks file and a fixed x86 rootfs size, and drops the
   `.vdi`/`.vmdk` images. Set `DATETIME` (and, if needed, the rootfs size) once
   per release.

4. x86 only: apply
   [`patches/meta-updater-wic-no-oe-path.patch`](patches/meta-updater-wic-no-oe-path.patch)
   to meta-updater (`git -C layers/meta-updater apply ...`). It is a build fix,
   not a reproducibility fix: wic runs outside BitBake and can't import `oe.path`.

5. Fetch everything first, then build:

   ```
   bitbake --runall=fetch torizon-docker
   bitbake torizon-docker
   ```

6. Compare `deploy/` between builders (for example `sha256sum` over all
   files, ignoring `*.testdata.json`), or record and verify in-toto links.

## Rules for release builds

- **Start from an empty OSTree repo** (`deploy/images/<machine>/ostree_repo`),
  otherwise the commit gets a parent and differs.
- **Use only caches from complete builds.** Never reuse a download directory or
  sstate written by a build that was killed: an interrupted `git clone` leaves a
  broken mirror that BitBake reuses.
- **Stop builds with SIGTERM, never SIGKILL.**
- **Don't fetch from two builds into one download directory at the same time.**
  Run `--runall=fetch` for one build at a time.
- **Keep `repro-sde-guard` enabled.** Without it, `rm_work` can delete a
  recipe's `SOURCE_DATE_EPOCH` file and a later packaging rerun silently uses the
  2011 fallback date.
- After changing only a layer commit, force the initramfs to rebuild: it embeds
  buildinfo too.

## What the layer changes

| File | Fixes |
|---|---|
| `classes/repro-sde-guard.bbclass` | Stops the build if a recipe that unpacks sources lost its `SOURCE_DATE_EPOCH` file |
| `classes/repro-image.bbclass` | Fixed ext4 UUID and hash seed, sorted and clamped tar archives, root-owned Tezi tarball, stable sizes in `image.json`, no hard links in `/usr/share/common-licenses` (cached = clean) |
| `files/wic/efiimage-sota-repro.wks` | Fixed GPT and ESP identifiers (x86) |
| `recipes-extended/ostree/` | OSTree summary time follows `SOURCE_DATE_EPOCH` |
| `classes/cyclonedx-export.bbclass` | Deterministic CycloneDX SBOMs (stable UUIDs, timestamps, order) |
| `recipes-devtools/jq/` | Avoids a timestamp race that regenerated the parser |
| `recipes-devtools/lshw/` | `gzip -n`, always rebuilds the shipped translation |
| `recipes-kernel/linux/kernel-devsrc.bbappend` | Deterministic `linux.tar.bz2` |
| `dynamic-layers/freescale-layer/` | Removes build host, user and date from the GPU driver |
| `dynamic-layers/toradex-bsp-common-layer/` (U-Boot) | Pins `u-boot-toradex` mainline (`SRCREV = "${AUTOREV}"`, used by verdin-imx8mp and verdin-am62p) per release; binman patch: fixed serial and validity from `SOURCE_DATE_EPOCH` in the K3 x509 boot certificates (`tiboot3.bin`, `tispl.bin`, `u-boot.img`) |
| `dynamic-layers/meta-ti-bsp/` (ti-k3-secdev) | Same fix in TI's signing scripts (signed firmware) |
| `classes/repro-ti-k3.bbclass` | TI K3: `gzip -n` for `linux.bin` |
| `dynamic-layers/meta-arm/` (OP-TEE) + `conf/repro-release.conf` | `sign_encrypt.py --deterministic-salt`: standard RSASSA-PSS TA signatures with the salt derived from the key and the image digest instead of random bytes |
| `conf/repro-release.conf` (host) | apparmor man pages from perl-native's `pod2man`, not `/usr/bin/pod2man`; NetworkManager helper paths (polkit agent, ip6tables, modprobe, dnsmasq) fixed instead of probed on the build host |
| `recipes-extended/fluentbit/` | bison `--file-prefix-map`: no build paths in the generated parsers (`fluentbit-src`) |
| `recipes-sota/rac/` | `tough` unpacked inside rac's source tree, so cargo hashes its path relative to the workspace and the crate hashes (symbol names) don't depend on the build directory |

Most of these belong upstream (oe-core, meta-oe, meta-freescale, meta-updater,
meta-cyclonedx, meta-torizon, U-Boot, OP-TEE, TI secdev, fluentbit); this layer is
the place to prove them first. Patches carry `Upstream-Status: Pending`.

## Known limits

- Tested scope: the `torizon/crops` build container on different hosts, clean
  and cached. For verdin-am62p also native builds on two hosts with different
  distributions and build paths: same bytes as the container build.
  verdin-imx8mp and intel-corei7-64 were tested in the container only.

- SPDX 3.0 SBOMs match in content but not in bytes: they embed task hashes that
  depend on each builder's hash-equivalence database. Starting from an empty
  hash-equivalence database should make them byte-identical too (not tested).
- `*.testdata.json` contains build paths and is excluded from comparisons.

## License

MIT, see [LICENSE](LICENSE).
