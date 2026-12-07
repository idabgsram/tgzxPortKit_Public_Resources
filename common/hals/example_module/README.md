# example_module

A tiny example of a reusable module. A module is a folder in `common/hals/`
with everything one feature needs, and an `install.sh` that copies it into
the partition being built. Any recipe can then add the feature with one line:

```sh
$resources/common/hals/example_module/install.sh $projectDir $resources/common/hals/example_module
```

(`$resources` is the resources folder; from a source recipe script it is
`$deviceSourceDir/../..`.)

This module adds a service that sets the prop `vendor.example_module.ran=1`
once the phone has booted.

| File | What it is |
| --- | --- |
| `install.sh` | runs on the build machine, inside `tgzx`: copies the files and sets owner, mode and SELinux label |
| `vendor/bin/example_module.sh` | runs on the phone: the service itself |
| `vendor/etc/init/example_module.rc` | init file that starts the service |
| `sepolicy/file_contexts` | SELinux label of the service file, appended to `vendor_file_contexts` |
| `sepolicy/example_module.cil` | SELinux domain and rules of the service, appended to `vendor_sepolicy.cil` |

Tips for your own modules:

- Take every path from the arguments (`$1` the partition tree, `$2` the
  module folder), never from the current folder.
- Give each copied file its owner (`chown`), mode (`chmod`) and SELinux label
  (`chcon`). A wrong label is the most common reason a service does not start.
- Exit with a non-zero status when something is wrong (`exit 1`) and call
  the module with `|| exit 1`, so the build stops instead of making a broken
  ROM.
- If the module needs a choice per device, take it as an extra argument
  (`install.sh <tree> <dir> <option>`).
- Write a README like this one: what the module is for, which ROMs and
  phones it was tested on, and how to check on the phone that it works.
