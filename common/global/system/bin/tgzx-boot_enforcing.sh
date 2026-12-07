#!/system/bin/sh
#
# tgzx-boot_enforcing.sh: installed as /system/bin/tgzx-boot.sh for build
# types ending in "enforcing" (see common/global/system.sh).
# It keeps SELinux enforcing.
#

setenforce 1
