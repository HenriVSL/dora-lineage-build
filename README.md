# LineageOS 22.2 (Android 15) for Sony Xperia X Performance (dora): build setup

Everything needed to build LineageOS 22.2 for the Sony Xperia X Performance (F8131 / F8132, codename `dora`,
Snapdragon 820 "tone" platform) with the **4.4 kernel**.

Install packages and instructions for users are in
[dora-lineage-releases](https://github.com/HenriVSL/dora-lineage-releases).

## Source repositories

| Path | Repository (branch `lineage-22.2-k4.4`) |
|---|---|
| device/sony/dora | [HenriVSL/android_device_sony_dora](https://github.com/HenriVSL/android_device_sony_dora) |
| device/sony/tone-common | [HenriVSL/android_device_sony_tone-common](https://github.com/HenriVSL/android_device_sony_tone-common) |
| vendor/sony | [HenriVSL/android_vendor_sony](https://github.com/HenriVSL/android_vendor_sony) |
| kernel/sony/msm8996 | [HenriVSL/android_kernel_sony_msm8996](https://github.com/HenriVSL/android_kernel_sony_msm8996) (Linux 4.4.302) |
| hardware/sony/thermanager | [HenriVSL/android_hardware_sony_thermanager](https://github.com/HenriVSL/android_hardware_sony_thermanager) |

These are forks of [sbot110](https://github.com/sbot110)'s LineageOS 22.2 trees (the "v11" snapshot of 2026-11-22).
What changed on top of that is listed in [docs/CHANGES.md](docs/CHANGES.md).

## Requirements

- A Linux build machine set up like any LineageOS 22.2 build guide describes (dora has no official page; the
  "Preparing the build environment" part of e.g. the [FP5 guide](https://wiki.lineageos.org/devices/FP5/build/)
  applies as is): `repo`, git with git-lfs, the usual build packages.
- About 130 GB of disk for a `--depth=1` checkout plus one build. Add ccache space if you use it.
- 16 GB RAM is enough with `-j8`. More parallel jobs need more memory.

## Build

```bash
mkdir -p ~/android/lineage-22.2 && cd ~/android/lineage-22.2

# 1. LineageOS 22.2 pinned to the exact AOSP/LineageOS revisions these trees were validated with
repo init -u https://github.com/LineageOS/android.git -b lineage-22.2 --git-lfs --depth=1
curl -L -o .repo/manifests/dora-pinned.xml \
  https://raw.githubusercontent.com/HenriVSL/android_device_sony_tone-common/lineage-22.2-k4.4/los22-local-patches/manifest-pinned.xml
repo init -m dora-pinned.xml

# 2. Device, vendor and kernel trees
mkdir -p .repo/local_manifests
curl -L -o .repo/local_manifests/dora.xml \
  https://raw.githubusercontent.com/HenriVSL/dora-lineage-build/main/local_manifests/dora.xml

repo sync -c -j8 --no-tags --no-clone-bundle --fail-fast

# 3. Patches for AOSP/LineageOS projects (Bluetooth, lmkd, VNDK v28/v29, kernel toolchain, libutils)
curl -L -o apply-patches.sh \
  https://raw.githubusercontent.com/HenriVSL/dora-lineage-build/main/scripts/apply-patches.sh
bash apply-patches.sh

# 4. Build
source build/envsetup.sh
lunch lineage_dora-bp1a-userdebug
m bacon
```

The install zip is `out/target/product/dora/lineage-22.2-<date>-UNOFFICIAL-dora.zip`. The matching recovery is
`out/target/product/dora/recovery.img`.

### Signing

Without your own keys the build is signed with the public AOSP test keys. Anything you share should be signed
with private keys. The simplest way is LineageOS's key template (see the
[signing guide](https://wiki.lineageos.org/signing_builds)):

```bash
mkdir -p vendor/lineage-priv
cp -r lineage/scripts/lineage-priv-template vendor/lineage-priv/keys
(cd vendor/lineage-priv/keys && ./keys.sh)
```

The build picks them up automatically. Keep `vendor/lineage-priv` private and backed up.

### ccache (optional)

Android 15 needs `CCACHE_EXEC` as well as `USE_CCACHE`:

```bash
export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache
ccache -M 50G
```

## Flashing a build by hand

From fastboot (power off, hold Volume Up while plugging in USB):

```bash
fastboot flash boot boot.img
fastboot flash system system.img
fastboot flash oem vendor.img       # this phone's /vendor is the "oem" partition
fastboot flash recovery recovery.img   # goes to FOTAKernel
fastboot format:ext4 userdata       # first install, or when changing signing keys
fastboot reboot
```

To start the recovery, get into fastboot with `adb reboot bootloader` (from Android, TWRP or the recovery) and run
`fastboot boot recovery.img`. Started from a powered-off phone (Volume Up + USB) it currently hangs with a black
screen; see [docs/CHANGES.md](docs/CHANGES.md#lineageos-recovery).

## License

The scripts and documentation in this repository are licensed under Apache-2.0. The source repositories keep their own
licenses (the kernel is GPL-2.0). Proprietary vendor files belong to their owners.
