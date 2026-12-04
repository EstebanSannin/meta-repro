FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# u-boot-toradex_mainline.bb builds the head of U-Boot main (SRCREV = "${AUTOREV}"), so two builds
# on different days get different sources. Several machines select it (verdin-imx8mp, verdin-am62p,
# ...). Pin the commit per release; 9d67454e920b (2026-11-24) is what the proven builds used.
REPRO_UBOOT_MAINLINE_SRCREV ??= "9d67454e920b3908529c9fc642a8c911db040896"
SRCREV = "${REPRO_UBOOT_MAINLINE_SRCREV}"

# binman: fixed serial and validity in the K3 x509 boot certificates when SOURCE_DATE_EPOCH is set
SRC_URI += "file://0001-binman-openssl-reproducible-x509-certificates.patch"
