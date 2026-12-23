# WallyOS system additions
IMAGE_INSTALL += "wallyos-system nano"

# Release images (oskr/prod, or WALLY_SLIM=1 in the environment) leave the developer tools out.
# Dev images keep them. nano stays everywhere.
WALLY_DEV_TOOLS = "btop htop strace gdbserver vim-tiny"
IMAGE_INSTALL:remove = "${@d.getVar('WALLY_DEV_TOOLS') if d.getVar('WALLY_SLIM_BUILD') == '1' else ''}"

# The kernel is booted from the boot partition (boot.img). The 8 MB copy in /boot is never read.
ROOTFS_POSTPROCESS_COMMAND += " wallyos_drop_unused;"
wallyos_drop_unused () {
    rm -f ${IMAGE_ROOTFS}/boot/zImage*
}

ROOTFS_POSTPROCESS_COMMAND += " wallyos_check_rootfs;"
wallyos_check_rootfs () {
    # no shared private SSH host keys in the image: each robot makes its own on first boot
    if ls ${IMAGE_ROOTFS}${sysconfdir}/ssh/ssh_host_*_key > /dev/null 2>&1; then
        bbfatal "WallyOS: private SSH host keys found in the image"
    fi
    if [ "${WALLY_SLIM_BUILD}" = "1" ]; then
        for f in btop htop strace gdbserver vim.tiny; do
            [ ! -e ${IMAGE_ROOTFS}${bindir}/$f ] || bbfatal "WallyOS: release image still has $f"
        done
    fi
}
