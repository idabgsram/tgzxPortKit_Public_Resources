#!/system/bin/sh
#
# tgzx-boot.sh: runs on the PHONE at early boot (see tgzx-boot.rc).
# This variant sets SELinux to permissive: handy while a port is new and
# its policy still has gaps. Release builds should aim for enforcing.
#

setenforce 0
