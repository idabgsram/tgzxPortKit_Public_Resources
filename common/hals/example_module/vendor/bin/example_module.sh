#!/vendor/bin/sh
#
# example_module.sh: runs on the PHONE, started by example_module.rc once
# the boot is complete. A real module would do its work here (write a sysfs
# node, set props from the hardware state, ...). This one only sets a prop
# so you can see that it ran:
#   adb shell getprop vendor.example_module.ran
#

setprop vendor.example_module.ran 1
