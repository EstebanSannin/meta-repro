FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# bison --file-prefix-map: no build paths in the generated parsers (fluentbit-src)
SRC_URI += "file://0001-cmake-keep-build-paths-out-of-the-generated-parsers.patch"
