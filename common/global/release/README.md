# Release files

`tgzx make <rom> <device> release` uses this folder when the device config
says `DEVICE_BUILD_OUTPUT=dynamic_zip`.

```
release/
└── dynamic_zip/                       copied into every release zip
    └── META-INF/com/google/android/
        └── update-binary              the updater
```

`tgzx` writes the rest of the zip itself: the updater script
(`META-INF/com/google/android/updater-script`, with the model check and the
list of partitions), the `dynamic_partitions_op_list` (the new layout of the
super partition) and the partition data. Files you add to `dynamic_zip/`
are copied into every zip as well.

## update-binary

`update-binary` is the program a custom recovery (TWRP, OrangeFox, ...) runs
when you flash the zip. It reads the updater script and writes the
partitions.

- Built from AOSP `bootable/recovery` (tag `android-12.1.0_r4`), the
  standard updater, with support added for `.tbp` partition data.
- Static aarch64 (arm64) binary, so it runs in any recent recovery.
- It finds the slot the phone is running by itself, so one zip works for
  slot A, slot B and non-A/B phones (unless the device config sets
  `DEVICE_RELEASE_TARGET_SLOT`).
- sha256:
  `3b7bd1e2d76de8b4485556eb9f5bfc304a9d7b0913ce9daef6a27493cd5b0f54`

Check your copy with:

```sh
sha256sum dynamic_zip/META-INF/com/google/android/update-binary
```

### The key slot

`.tbp` data (`DEVICE_RELEASE_NEW_DATA_FORMAT=tbp`, the default) is
compressed and encrypted with your own key, which you create once with
`tgzx key init`. The updater needs that key to install the data, so it has a
key slot inside the binary.

**The key slot of the file in this folder is empty**, and it must stay
empty. When `tgzx` builds a release zip, it copies `update-binary` into the
zip and writes your key into that copy only. So every zip carries the key of
the person who built it, and this file never holds anyone's key.

With `DEVICE_RELEASE_NEW_DATA_FORMAT=br` the data is plain brotli and no key
is used.
