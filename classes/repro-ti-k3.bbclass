# Reproducible TI K3 boot images: linux.bin
#
# linux.bin (oe-core kernel-uboot via kernel-fit-extra-artifacts, and meta-ti
# kernel-uboot-legacyhs for ti-falcon): "gzip -9" stores the file mtime. Use gzip -n.
# (The x509 boot certificates are made reproducible by patches to U-Boot binman and
# ti-k3-secdev, see dynamic-layers/.)
#
# Use with: INHERIT += "repro-ti-k3"

python () {
    f = d.getVar('uboot_prep_kimage', False)
    if f:
        g = f.replace('gzip -9 "$linux_bin"', 'gzip -9 -n "$linux_bin"').replace('gzip -9 linux.bin', 'gzip -9 -n linux.bin')
        if g != f:
            d.setVar('uboot_prep_kimage', g)
}
