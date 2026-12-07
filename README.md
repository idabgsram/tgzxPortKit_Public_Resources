# tgzxPortKit example resources

Example recipes for the `tgzx` command line tool
([tgzxPortKit-CLI](https://github.com/idabgsram/tgzxPortKit-CLI)), which ports
Android ROMs from one phone to another.

`tgzx` needs a **resources folder**: the recipes that say how to take a
source ROM apart, what to change, and how to fit it onto your phone. This
repository is such a folder, with one made-up source ROM
(`sample_a0_device`) and one made-up phone (`sample_device`). Every script
is commented line by line. Use it to learn how recipes work, and as a
starting point for your own.

Nothing here belongs to a real phone, and there are no firmware files.

## Contents

- [Quick start](#quick-start)
- [Words used here](#words-used-here)
- [Folder layout](#folder-layout)
- [How a build runs](#how-a-build-runs)
- [Scripts: names, order and arguments](#scripts-names-order-and-arguments)
- [Config keys](#config-keys)
- [Make your own recipes](#make-your-own-recipes)
- [What the samples show](#what-the-samples-show)
- [Writing scripts for the built-in shell](#writing-scripts-for-the-built-in-shell)
- [Release zips](#release-zips)

## Quick start

1. Install `tgzx` (see the tgzxPortKit-CLI README) and check it:

   ```sh
   tgzx --version
   tgzx tools check
   ```

2. Get this repository, branch `cli-release`:

   ```sh
   git clone -b cli-release https://github.com/idabgsram/tgzxPortKit_Public_Resources.git my-resources
   ```

3. Check that every sample script is understood by `tgzx`:

   ```sh
   tgzx sh --check my-resources
   ```

4. Tell `tgzx` where the resources are, with `--resources` on each command
   or once for your shell:

   ```sh
   export TGZX_RESOURCES=$PWD/my-resources
   ```

5. Make your own source and device recipes from the samples (see
   [Make your own recipes](#make-your-own-recipes)), put the firmware in
   their `images/` folders, and build:

   ```sh
   tgzx make <rom> <device> debug --resources my-resources
   ```

   The samples themselves have no firmware, so `tgzx make sample_a0_device
   sample_device` stops right away with
   `source rom sample_a0_device has no system image`. That is expected.

## Words used here

- **Source ROM**: the ROM you port *from*. Its system side (`system`,
  `system_ext`, `product`) goes into the new ROM.
- **Target device** (or just device): the phone you port *to*. Its vendor
  side (`vendor`, `odm`, kernel modules) stays, because it matches the
  phone's hardware and kernel.
- **Recipe**: a folder with a `config` file and shell scripts. There are
  source recipes (`sources/<rom>/`) and device recipes
  (`base_devices/sdk<N>/<device>/`).
- **Partition tree**: during a build, each partition is unpacked into a
  folder. Scripts change the files in these folders. `tgzx` then builds
  the images again.
- **Build type**: the third argument of `tgzx make`: `debug`, `release`, or a
  variant like `debug_enforcing`. Scripts get it and can act on it.

## Folder layout

```
.
├── sources/                               source ROM recipes
│   └── sample_a0_device/
│       ├── config                         SOURCE_* settings
│       ├── images/                        the source firmware goes here
│       ├── excludes/                      files to remove before the scripts run
│       │   ├── system.list                  (debug builds)
│       │   ├── system_release.list          (release builds)
│       │   └── sample_region.list
│       ├── system.sh                      scripts, one per partition
│       ├── system_ext.sh
│       ├── product.sh
│       ├── vendor.sh
│       ├── system.sample_device.sh        only when built for sample_device
│       ├── vendor.sample_device.sh        only when built for sample_device
│       ├── post-build.sample_device.sh    after the images, only for sample_device
│       ├── sample_device/                 files used only for sample_device
│       │   ├── system/etc/...
│       │   ├── vendor/etc/selinux/sample_pair.cil
│       │   └── overlay/SampleFrameworkResOverlay/
│       └── release/sample_device/dynamic_zip/config
│                                          zip extras of this source + device pair
│
├── base_devices/                          target device recipes
│   └── sdk0/                              SDK level of the SOURCE ROM (see below)
│       └── sample_device/
│           ├── config                     DEVICE_* settings
│           ├── images/                    the phone's stock firmware goes here
│           ├── excludes/vendor.list       files to remove from the stock vendor
│           ├── system.sh                  device scripts, one per partition
│           ├── system_ext.sh
│           ├── product.sh
│           ├── vendor.sh
│           ├── post-build.sh              after the images are built
│           ├── system/etc/...             files the device scripts copy in
│           ├── vendor/etc/...
│           └── release/dynamic_zip/config extra images for the release zip
│
└── common/
    ├── global/                            runs for every build
    │   ├── system.sh
    │   ├── vendor.sh
    │   ├── system/bin/tgzx-boot.sh        files the global scripts copy in
    │   ├── system/bin/tgzx-boot_enforcing.sh
    │   ├── system/etc/init/tgzx-boot.rc
    │   └── release/                       what release zips are made from
    │       ├── README.md
    │       └── dynamic_zip/META-INF/com/google/android/update-binary
    ├── sdk0/system.sh                     runs for every source ROM of one SDK level
    ├── hals/example_module/               a reusable module with install.sh
    └── patches/example_jar_patch/         a reusable jar patch (APKEditor + smali)
```

**Why `sdk0`?** Device recipes are grouped by the Android SDK level of the
*source ROM*. `tgzx` reads `ro.build.version.sdk` from the source system's
`build.prop` and then looks for the device in `base_devices/sdk<N>/`. So
porting an Android 16 ROM (SDK 36) to your phone uses
`base_devices/sdk36/<device>/`. `sdk0` is a made-up level for the samples;
real ROMs never have it.

## How a build runs

`tgzx make <rom> <device> <build type>` does this:

1. Reads `sources/<rom>/config`, finds the source images, and reads the
   source system's `build.prop` to learn its SDK level.
2. Reads `base_devices/sdk<N>/<device>/config` and finds the phone's images.
3. Unpacks every partition into a folder (a partition tree) and applies the
   exclude lists.
4. Prepares the partitions to build: `SOURCE_COPY_IMAGE` partitions start
   from the source ROM, `DEVICE_USE_IMAGE` partitions from the phone. On a
   system-as-root phone the system starts from the phone's root folder with
   the source ROM's `/system` (and any `SOURCE_EMBED_SYSTEM_IMAGE`
   partitions) put into it.
5. Runs the scripts (next section).
6. Checks the SELinux policy with `secilc` when it is installed (log in
   `work/logs/selinux/`).
7. Builds the images (ext4 or EROFS), the super image, runs the post-build
   scripts, and for `release` builds the zip.

The output goes to `work/out/<rom>_<device>_out/`.

## Scripts: names, order and arguments

### Names

| Script | Runs |
| --- | --- |
| `common/global/<partition>.sh` | every build |
| `common/sdk<N>/<partition>.sh` | every build of a source ROM with SDK level N |
| `sources/<rom>/<partition>.sh` | every build of this ROM |
| `sources/<rom>/<partition>.<device>.sh` | only when this ROM is built for this device |
| `base_devices/sdk<N>/<device>/<partition>.sh` | every build for this device |
| `sources/<rom>/post-build.<device>.sh` | after the images, only for this ROM + device |
| `base_devices/sdk<N>/<device>/post-build.sh` | after the images, every build for this device |

`<partition>` is the partition name: `system`, `system_ext`, `product`,
`vendor`, `odm`, ... Every script is optional: missing ones are skipped.

### Order

The partitions are handled one after the other. First the
`SOURCE_COPY_IMAGE` partitions, then the `DEVICE_USE_IMAGE` ones, each group
in this order: `odm_dlkm`, `product`, `system`, `system_ext`, `vendor`,
`vendor_dlkm`, then any other name alphabetically.

For each `SOURCE_COPY_IMAGE` partition:

1. `common/global/<p>.sh`
2. `common/sdk<N>/<p>.sh`
3. `sources/<rom>/<p>.sh`
4. `sources/<rom>/<p>.<device>.sh`
5. `base_devices/sdk<N>/<device>/<p>.sh`

For each `DEVICE_USE_IMAGE` partition the same, without step 4.

Then, for the partitions in `SOURCE_MAKE_FILE`, the source scripts that have
not run yet. This is where `sources/<rom>/vendor.<device>.sh` runs for a
`DEVICE_USE_IMAGE` vendor: at the very end, after the device's `vendor.sh`.

After the images are built: `sources/<rom>/post-build.<device>.sh`, then
`base_devices/sdk<N>/<device>/post-build.sh`.

If a script fails (an error, or a non-zero exit status), the build stops.

For the samples (`tgzx make sample_a0_device sample_device`) that is:

```
product:  sources/sample_a0_device/product.sh
          base_devices/sdk0/sample_device/product.sh
system:   common/global/system.sh
          common/sdk0/system.sh
          sources/sample_a0_device/system.sh
          sources/sample_a0_device/system.sample_device.sh
          base_devices/sdk0/sample_device/system.sh
system_ext: sources/sample_a0_device/system_ext.sh
          base_devices/sdk0/sample_device/system_ext.sh
vendor:   common/global/vendor.sh
          sources/sample_a0_device/vendor.sh
          base_devices/sdk0/sample_device/vendor.sh
          sources/sample_a0_device/vendor.sample_device.sh   (at the end)
after the images:
          sources/sample_a0_device/post-build.sample_device.sh
          base_devices/sdk0/sample_device/post-build.sh
```

### Arguments

Every script gets the paths and settings it needs as `$1`, `$2`, ... The
sample scripts give them names at the top; use the same names in yours.

`common/global/<p>.sh`:

| | Name | Value |
| --- | --- | --- |
| `$1` | `projectDir` | the partition tree being built (change files here) |
| `$2` | `commonDir` | `common/global` |
| `$3` | `buildType` | `debug`, `release`, `debug_enforcing`, ... |
| `$4` | `toolsDirectory` | the tools folder (APKEditor, apktool, smali, ...) |
| `$5` | `isSar` | `DEVICE_SYSTEM_AS_ROOT` of the device (`true`/`false`) |
| `$6` | `builderName` | user name of whoever runs the build |
| `$7` | `builderMachine` | name of the build machine's OS |
| `$8` | `sourceCodeName` | the source recipe name (`<rom>`) |
| `$9` | `deviceCodeName` | the device recipe name (`<device>`) |
| `${10}` | `featureConfig` | `DEVICE_FEATURE_CONFIG` of the device |

`common/sdk<N>/<p>.sh`:

| | Name | Value |
| --- | --- | --- |
| `$1` | `projectDir` | the partition tree being built |
| `$2` | `sdkDir` | `common/sdk<N>` |
| `$3` | `buildType` | build type |
| `$4` | `toolsDirectory` | tools folder |
| `$5` | `isSar` | `DEVICE_SYSTEM_AS_ROOT` of the device |
| `$6` | `featureConfig` | `DEVICE_FEATURE_CONFIG` |

`sources/<rom>/<p>.sh` and `sources/<rom>/<p>.<device>.sh`:

| | Name | Value |
| --- | --- | --- |
| `$1` | `projectDir` | the partition tree being built |
| `$2` | `sourceDir` | the source ROM's partition, untouched (read only) |
| `$3` | `deviceSourceDir` | the source recipe folder, `sources/<rom>` |
| `$4` | `buildType` | build type |
| `$5` | `toolsDirectory` | tools folder |
| `$6` | `featureConfig` | `DEVICE_FEATURE_CONFIG` (in `<p>.sh`) |
| `$6` | `deviceDir` | the device recipe folder (in `<p>.<device>.sh`) |
| `$7` | `featureConfig` | `DEVICE_FEATURE_CONFIG` (in `<p>.<device>.sh`) |

`base_devices/sdk<N>/<device>/<p>.sh`:

| | Name | Value |
| --- | --- | --- |
| `$1` | `projectDir` | the partition tree being built |
| `$2` | `targetDir` | the phone's stock partition, untouched (read only) |
| `$3` | `deviceTargetDir` | the device recipe folder |
| `$4` | `buildType` | build type |
| `$5` | `toolsDirectory` | tools folder |
| `$6` | `featureConfig` | `DEVICE_FEATURE_CONFIG` |

Post-build scripts:

| | `sources/<rom>/post-build.<device>.sh` | `base_devices/.../post-build.sh` |
| --- | --- | --- |
| `$1` | folder that holds the output folder (`work/out`) | same |
| `$2` | output folder name (`<rom>_<device>_out`) | same |
| `$3` | the source recipe folder | the device recipe folder |
| `$4` | build type | build type |
| `$5` | tools folder | tools folder |
| `$6` | the device recipe folder | (none) |

**Other partitions.** Each partition of the build has three folders next to
each other: `<p>_src` (the source ROM's partition), `<p>_target` (the
phone's stock partition) and `<p>_build` (the one being built). A script
reaches the others through `..`, for example `$sourceDir/../odm_src` or
`$projectDir/../system_build`.

**System-as-root.** On a system-as-root phone the system tree is the root
folder: `/system` files are in `$projectDir/system/`, so the system
`build.prop` is `$projectDir/system/build.prop`. Other partitions have their
files at the top (`$projectDir/build.prop` for vendor,
`$projectDir/etc/build.prop` for product and system_ext).

## Config keys

### Source recipe (`sources/<rom>/config`)

| Key | Meaning |
| --- | --- |
| `SOURCE_IMAGE_FILE` | firmware file in `images/` that holds the partitions: super image, `payload.bin`, zip or tar. Partition images placed directly in `images/` are used first |
| `SOURCE_AB_SLOT` | `true` when the source images have slot names (`system_a`) |
| `SOURCE_SYSTEM_AS_ROOT` | `true` when the source system image has its files under `/system` |
| `SOURCE_MAKE_FILE` | every source partition to read (must include `system`) |
| `SOURCE_COPY_IMAGE` | partitions built from the source ROM (usually `product,system,system_ext`) |
| `SOURCE_EMBED_SYSTEM_IMAGE` | source partitions merged into the root of the built system |
| `SOURCE_CREATE_IMAGE` | partitions made empty, for scripts to fill |
| `SOURCE_PARTITION_<P>_EXTRA_SIZE` | bytes added to the ext4 size of partition `<P>` (e.g. `SOURCE_PARTITION_SYSTEM_EXTRA_SIZE`) |
| `SOURCE_NAME` | free text for you; not read by `tgzx` |

### Device recipe (`base_devices/sdk<N>/<device>/config`)

| Key | Meaning |
| --- | --- |
| `DEVICE_IMAGE_FILE` | firmware file in `images/` with the stock partitions |
| `DEVICE_AB_SLOT` | `true` for an A/B phone: reads `<p>_a` images, builds a super image with both slots |
| `DEVICE_MAKE_FILE` | every stock partition to read |
| `DEVICE_USE_IMAGE` | partitions built from the phone's own images (usually `vendor`, `odm`, `vendor_dlkm`, `odm_dlkm`) |
| `DEVICE_SYSTEM_AS_ROOT` | `true` when the phone is system-as-root (needs `system` in `DEVICE_MAKE_FILE`) |
| `DEVICE_SUPER_IMAGE` | `true` to build `super.img` |
| `DEVICE_SUPER_SIZE` | size of the phone's super partition in bytes; the build stops when the images do not fit |
| `DEVICE_IMAGE_OUTPUT_FILESYSTEM` | file system for debug builds: `ext4` or `erofs` |
| `DEVICE_IMAGE_RELEASE_OUTPUT_FILESYSTEM` | file system for release builds: `ext4` or `erofs` |
| `DEVICE_BUILD_OUTPUT` | release package: `dynamic_zip` (flashable zip) or `super_zip` (zip of images + super) |
| `DEVICE_RELEASE_NEW_DATA_FORMAT` | data in the dynamic zip: `tbp` (default, encrypted with your key) or `br` (plain brotli) |
| `DEVICE_RELEASE_TARGET_SLOT` | slot the dynamic zip writes: `auto` (default, the running slot), `a` or `b` |
| `DEVICE_ASSERT_MODEL` | comma list of `ro.product.model` values the zip accepts |
| `DEVICE_FEATURE_CONFIG` | free comma list passed to every script, for your own switches |
| `DEVICE_PARTITION_<P>_EXTRA_SIZE` | bytes added to the ext4 size of partition `<P>` |
| `DEVICE_NAME`, `DEVICE_CODE`, `DEVICE_CHIPSET`, `DEVICE_VENDOR_SDK`, `DEVICE_LCD_DENSITY` | free values for you and your scripts; not read by `tgzx` |

A partition can not be in both `SOURCE_COPY_IMAGE` and `DEVICE_USE_IMAGE`.

## Make your own recipes

### A device recipe for your phone

1. Find the SDK level of the ROM you want to port: `ro.build.version.sdk`
   in its system `build.prop` (35 = Android 15, 36 = Android 16).
2. Copy the sample:

   ```sh
   cp -r base_devices/sdk0/sample_device base_devices/sdk36/myphone
   ```

3. Edit `base_devices/sdk36/myphone/config`:
   - `DEVICE_AB_SLOT`, `DEVICE_SYSTEM_AS_ROOT` for your phone;
   - `DEVICE_SUPER_SIZE`: the size of your super partition in bytes;
   - `DEVICE_MAKE_FILE` and `DEVICE_USE_IMAGE`: the partitions your phone
     has (`adb shell ls /dev/block/by-name` lists them);
   - `DEVICE_ASSERT_MODEL`: your phone's `ro.product.model`.
4. Put your phone's stock firmware into `images/` (see `images/README.md`).
5. Go through the scripts. Keep the blocks your phone needs, remove the
   sample blocks, and change names and values. Delete scripts you do not
   need.

### A source recipe for a ROM

1. Copy the sample:

   ```sh
   cp -r sources/sample_a0_device sources/myrom
   ```

2. Edit `sources/myrom/config`: `SOURCE_IMAGE_FILE`, `SOURCE_AB_SLOT`,
   `SOURCE_SYSTEM_AS_ROOT`, and the partition lists.
3. Put the ROM's firmware into `images/`.
4. Rename the per-device files to your device's name:
   `system.sample_device.sh` → `system.myphone.sh`,
   `vendor.sample_device.sh` → `vendor.myphone.sh`,
   `post-build.sample_device.sh` → `post-build.myphone.sh`, the
   `sample_device/` folder → `myphone/`, and
   `release/sample_device/` → `release/myphone/`.
5. Edit the exclude lists in `excludes/` and the scripts.

### Build and test

```sh
tgzx sh --check my-resources/sources/myrom       # every script parses
tgzx make myrom myphone debug --resources my-resources
```

The first build of a new port rarely boots. Flash the debug images, read the
log (`adb logcat`, `adb shell dmesg`), fix one problem in the scripts,
build again. To try one script without a full build, run it by hand on an
unpacked image. `tgzx utils unpack` makes a workspace folder; its `tree/`
folder holds the files:

```sh
tgzx utils unpack system.img ws/system           # raw (not sparse) image
tgzx sh --ws ws/system --resources my-resources \
    my-resources/sources/myrom/system.sh ws/system/tree ws/system/tree my-resources/sources/myrom debug ~/.cache/tgzx/tools
tgzx utils repack --to ext4 ws/system system-new.img
```

(Here the same tree is passed as `$1` and `$2`, so the script reads from the
tree it changes. In a real build `$2` is the untouched source partition.)

## What the samples show

Each sample script is a list of commented blocks, one technique per block.
Blocks marked OPTIONAL only run when the files they need exist, so the
samples run on any ROM. When you copy a block, remove that check for files
your port really needs: then a missing file stops the build instead of
making a broken ROM.

| Technique | Where |
| --- | --- |
| Add, change and comment out `build.prop` lines | `common/global/system.sh`, `sources/.../system.sh`, `vendor.sh`, `product.sh` |
| Property contexts for new props | `common/global/system.sh`, `common/global/vendor.sh`, `sources/.../vendor.sh` |
| Install a boot script with an init `.rc`, file label and policy | `common/global/system.sh` |
| Debug and enforcing build variants | `common/global/system.sh` |
| Remove the precompiled vendor policy | `common/global/vendor.sh` |
| Remove apps (script and exclude lists) | `sources/.../system.sh`, `excludes/` |
| Delete policy lines an older vendor can not load | `sources/.../system.sh`, `system_ext.sh` |
| Patch a framework jar with APKEditor (decompile, sed on smali, build) | `common/patches/example_jar_patch/patch.sh` |
| Edit an OEM feature XML for one phone | `sources/.../system.sample_device.sh` |
| Copy files from the source vendor, or another partition through `..` | `sources/.../vendor.sh` |
| Replace a HAL service: binary, libraries, `.rc`, VINTF fragment, with `chown`/`chmod`/`chcon` | `sources/.../vendor.sample_device.sh` |
| Remove a `<hal>` block from a VINTF manifest | `sources/.../vendor.sample_device.sh` |
| Append `vendor_file_contexts`, `vendor_service_contexts`, `vendor_property_contexts` and a `.cil` | `sources/.../vendor.sample_device.sh` |
| Install a reusable module through its `install.sh` | `common/hals/example_module/` |
| Place a shim library (check undefined symbols first) | `sources/.../vendor.sample_device.sh` |
| Place a runtime resource overlay (RRO) | `sources/.../vendor.sample_device.sh` |
| Overwrite file content but keep owner, mode and label (`rsync --inplace`) | `base_devices/.../vendor.sh` |
| Feature flags from `DEVICE_FEATURE_CONFIG` | `base_devices/.../system.sh`, `vendor.sh` |
| Post-build scripts | `post-build.sample_device.sh`, `post-build.sh` |
| Release zip extras | `release/dynamic_zip/config` files |

## Writing scripts for the built-in shell

`tgzx` runs recipe scripts on its own built-in shell, not on your system's
bash. It understands bash syntax (variables, `if`, `for`, functions,
`$(...)`, pipes, `[[ ... ]]`), but only these commands exist:

```
awk basename cat chcon chmod chown cp cut date dirname getfattr grep head
hostname java ln ls lsb_release mkdir mv rm rsync sed setfattr sudo tail tee
touch tr uniq unzip wc whoami xz zip zipalign
```

plus the shell's own builtins (`echo`, `printf`, `test`/`[`, `cd`, `exit`,
...), and other `.sh` scripts of the resources folder or the tools folder.
No other program on your machine is run (apart from `java`).

Good to know:

- There is no root and nothing is mounted. `sudo` is accepted and does
  nothing: `sudo cp a b` simply runs `cp a b`.
  Why the samples still use `sudo`: many existing recipes were written to run
  in a normal Linux shell, where the partition images were mounted and only
  root could write into them, so every write had `sudo` in front. Keeping it
  means those recipes run here unchanged, and the samples look like the
  recipes you will find. In your own new scripts you can leave it out.
  `tgzx` keeps each file's owner, mode and SELinux label itself:
  set them with `chown`, `chmod` and `chcon` like on a real file system.
- `cp -a` keeps owner, mode and label of the source file; plain `cp` onto
  an existing file keeps the label of the file it replaces. New files need
  `chown`, `chmod` and `chcon`.
- Common labels: `system_file` (system files), `vendor_file` (vendor
  binaries and libraries), `vendor_configs_file` (vendor `etc/` files),
  `vendor_overlay_file` (vendor overlays), and a `*_exec` type for each
  service binary.
- Use `${10}` for the tenth argument; `$10` means `$1` followed by `0`.
- A script can change only the partition trees of the build. Files in the
  resources folder and the tools folder are read only.
- `tgzx sh --check <folder or file>` finds syntax errors and commands that
  do not exist, without running anything.

## Release zips

With `release` builds and `DEVICE_BUILD_OUTPUT=dynamic_zip`, `tgzx` builds a
flashable zip from `common/global/release/dynamic_zip/` (the updater) plus
the images. The partition data is encrypted with your key by default, so
create it once:

```sh
tgzx key init
```

See `common/global/release/README.md` for what the updater is and how the
key gets into each zip, and the device's `release/dynamic_zip/config` for
adding images like `boot.img` to the zip.

## License

The sample recipes are free to use, copy and change for your own ports.
