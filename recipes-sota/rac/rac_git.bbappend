# Keep the build path out of rac's crate hashes.
#
# rac_git.bb points cargo at tough and olpc-cjson with [patch] path entries under ${UNPACKDIR}/tough,
# outside rac's source tree. Cargo hashes a path source outside the workspace root by its absolute
# path into -C metadata, which changes the symbol names of tough, olpc-cjson and rac, and with them
# the layout of the whole binary, whenever the build directory changes. Unpack tough inside ${S}
# instead: cargo then hashes the path relative to the workspace root.
TOUGH_SRC_URI = "git://github.com/toradex/tough.git;protocol=https;branch=rac;name=tough"
SRC_URI:remove = "${TOUGH_SRC_URI};destsuffix=tough"
SRC_URI += "${TOUGH_SRC_URI};destsuffix=${BP}/tough"

cargo_add_rac_patch_paths() {
    sed -i 's|tough =.*|tough = { path = "${S}/tough/tough" }|g' ${CARGO_HOME}/config.toml
    sed -i '/olpc-cjson =.*/d' ${CARGO_HOME}/config.toml
    sed -i '/^tough =.*/a olpc-cjson = { path = "${S}/tough/olpc-cjson" }' ${CARGO_HOME}/config.toml
}
