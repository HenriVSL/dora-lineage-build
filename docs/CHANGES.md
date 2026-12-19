# Changes on top of sbot110's LineageOS 22.2 "v11" trees

Base: sbot110's `Lineageos-22.2` snapshot of 2026-11-22 (kernel 4.4.302, SELinux permissive).
Every change below is a commit on branch `lineage-22.2-k4.4` of the matching HenriVSL fork.

## Radio, calls and data

- **Former VNDK libraries installed to /vendor** (tone-common `a923a4a`). Android 15 (VNDK 202404) only gives vendor
  code /vendor plus LLNDK. The Oreo radio blobs (qcrild, netmgrd, cnd, dataqti), sensors.ssc, IMS video/WFD and
  Widevine failed to link (`libsqlite`, `libnetutils`, `libpower`, `libion`, `libprotobuf-cpp-lite-v29`).
- **libutils RefBase guard for vendor code** (system/core patch in `los22-local-patches`). The Qualcomm pm-service blob
  keeps RefBase objects on the stack and aborted on Android 14+'s `check_not_on_stack()`, which left the modem offline.
  The check is skipped only in the vendor variant of libutils.
- **Multi-SIM mode from the model** (tone-common `2614d3f`). `vendor.prop` forced DSDS on every model, so the
  single-SIM F8131 ran two phone stacks against a single-SIM modem and never powered the radio on. The Android
  property now follows the LTALabel-based vendor property.
- **ATFWD seccomp** (vendor/sony `72d30f7`): allow `gettid`; the daemon died with SIGSYS.
- **qcrild2 only on dual-SIM** (vendor/sony `72d30f7`).
- **Trusted UI service no longer installed** (vendor/sony `72d30f7`, tone-common `338d6d8`). Unused, and it aborts
  in libhidlbase on Android 15.

## Kernel

- **leds-qpnp-flash: don't sleep in brightness_set** (kernel `5145141f`). The camera flash driver turned the flash
  off from atomic context on every camera close ("scheduling while atomic"). That corrupted the preempt count, and a
  later page fault in the camera HAL panicked the kernel. It showed up when the camera service restarted.

## SELinux enforcing

tone-common `1748c51`:

- `genfs_contexts` paths are relative to sysfs (`/devices/...`, not `/sys/devices/...`); the old LED and LPASS
  labels never matched. Added labels for dora's subsystem names, charger power_supply and extcon, the eMMC queue and
  the touchscreen wakeup node.
- The Oreo blobs' tuning properties (camera, fastrpc, hvdcp, cnss, audio calibration, rfkill, IWLAN) get their own
  vendor labels instead of reading `default_prop` (neverallowed on Android 15).
- Properties read by system code moved from `vendor.prop` to `product.prop`.
- `cpu_max_freq` is 0644 so thermanager (root) needs no `dac_override`.
- `/data/vendor/mediadrm` is created in post-fs-data (vendor init can't watch `init.svc.mediadrm` when enforcing).
- `androidboot.selinux=permissive` removed.

device/sony/dora `ea93ad5`: removed vendor props that nothing reads and vendor init may not set
(`persist.qfp`, `ro.usb.pid_suffix`).

## Performance and thermal

- **libthermalclient stub** (tone-common `f0881c1`). The Oreo `libqti-perfd` blob links against libthermalclient,
  which was never shipped. The perf HAL couldn't load perfd, so every power HAL boost failed ("Failed to acquire lock")
  and there were no touch or app-launch boosts.
- **Skin-temperature CPU/GPU throttling starts 5 °C later** (device/sony/dora `37c81b4`). Charging limits keep Sony's
  thresholds; CPU-die protection (75/78/90 °C) and the shutdown rules are unchanged. thermanager applies the
  highest level any rule asks for.

## Double-tap to wake

- `config_supportDoubleTapWake` set to true (tone-common `e92a520`). The framework never enabled the gesture.
- `clearpad.kl` maps key 143 (tone-common `35cd3d9`). The touchscreen sends KEY_WAKEUP (143) on a double tap, but
  only code 531 was mapped, so Android dropped it.

## LineageOS recovery

tone-common `512070b`. sbot110's trees were only used with TWRP; the LineageOS recovery built from them could not be
used:

- `init.recovery.qcom.rc` creates the `/dev/block/bootdevice` link. Only the main ROM's `init.qcom.rc` made it, so
  recovery found none of the partitions its fstab names (cache, userdata, system, oem).
- The same file switches recovery USB to configfs (the tone kernel has no `android_usb`). Before that, adb and
  sideload never appeared on the PC.
- `TARGET_RECOVERY_UI_BLANK_UNBLANK_ON_INIT`: when booted with `fastboot boot`, the bootloader leaves the panel off
  (`display_status=off`) and the screen stayed black until it was blanked and unblanked once.

Still open:

- Booted with `fastboot boot` from a cold start (phone powered off, then Volume Up + USB), the recovery hangs with
  a black screen and never appears on USB. After a warm reboot into the bootloader (`adb reboot bootloader` from
  Android, TWRP or the recovery itself) it works. Not caused by SELinux, the USB change or the microSD card (all
  tested).
- dora has no `misc` partition. Recovery reports "Failed to clear BCB message" and, after Format data,
  "Data wipe failed" (memtag reset); the format itself completes. `adb reboot recovery` from Android 15 does nothing
  because init can't write the bootloader message.

## Tested on F8131

Boot and setup, display and touch, Wi-Fi, mobile data (LTE), calls (audio both ways), SMS, both cameras and flash,
fingerprint, sensors, location, audio, GApps (MindTheGapps), SELinux enforcing, install from TWRP 3.4.0, install from LineageOS recovery
(warm-booted; Format data → ROM → MindTheGapps → boot, /data on f2fs).
Not working: VoLTE / VoWiFi.
