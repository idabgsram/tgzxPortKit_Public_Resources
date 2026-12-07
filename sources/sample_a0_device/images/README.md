# Source ROM firmware

Put the source ROM's firmware here. Any of these works:

- the file named in `SOURCE_IMAGE_FILE` (`../config`), for example
  `super.img`. It can be a super image, a `payload.bin`, a firmware zip
  (with a `super.img` or `payload.bin` inside) or a tar file (also a Samsung
  AP `.tar.md5`, with lz4-packed images);
- or the partition images themselves, named after the partitions:
  `system.img`, `system_ext.img`, `product.img`, `vendor.img`, ...
  (with `SOURCE_AB_SLOT=true`: `system_a.img`, ...). Sparse or raw, ext4 or
  EROFS. Images placed here are used before the firmware file.

```
images/
├── super.img          one firmware file ...
└── system.img         ... or the partition images (these win)
```

These files are large. The `.gitignore` at the top of the repository keeps
`*.img` and other firmware files out of git.
