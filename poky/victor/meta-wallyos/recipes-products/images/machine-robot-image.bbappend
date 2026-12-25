# WallyOS system additions
IMAGE_INSTALL += "wallyos-system nano"

# Firmware name in /build.prop (ro.build.os.cfw.name / ro.build.os.cfw.prettyname, written by
# meta-anki's mdm-bootimg.inc gen_buildprop). This layer's appends run last, so these win.
WHAT_OS_AM_I = "wallyos"
PRETTY_OS_NAME = "WallyOS"
IMAGE_PREPROCESS_COMMAND:append = " wallyos_check_buildprop;"
wallyos_check_buildprop () {
    b=${IMAGE_ROOTFS}/build.prop
    grep -q '^ro.build.os.cfw.name=wallyos$' $b || bbfatal "WallyOS: build.prop cfw.name is not wallyos"
    grep -q '^ro.build.os.cfw.prettyname=WallyOS$' $b || bbfatal "WallyOS: build.prop cfw.prettyname is not WallyOS"
}

# Release images (oskr/prod, or WALLY_SLIM=1 in the environment) leave the developer tools out.
# Dev images keep them. nano stays everywhere.
WALLY_DEV_TOOLS = "btop htop strace gdbserver vim-tiny"
IMAGE_INSTALL:remove = "${@d.getVar('WALLY_DEV_TOOLS') if d.getVar('WALLY_SLIM_BUILD') == '1' else ''}"

# The kernel is booted from the boot partition (boot.img). The 8 MB copy in /boot is never read.
ROOTFS_POSTPROCESS_COMMAND += " wallyos_drop_unused;"
wallyos_drop_unused () {
    rm -f ${IMAGE_ROOTFS}/boot/zImage*
    if [ "${WALLY_SLIM_BUILD}" = "1" ]; then
        # leftovers of the dev tools: btop's config (extra-conf) and the shell setup pointing at vim/btop
        rm -f ${IMAGE_ROOTFS}${sysconfdir}/btop.conf
        sed -i -e '/^alias btop=/d' -e "/^alias vi='vim'/d" -e 's/^EDITOR="vim"/EDITOR="nano"/' ${IMAGE_ROOTFS}${sysconfdir}/profile
    fi
}

ROOTFS_POSTPROCESS_COMMAND += " wallyos_check_rootfs;"
do_rootfs[depends] += "qemu-native:do_populate_sysroot"
wallyos_check_rootfs () {
    # no shared private SSH host keys in the image: each robot makes its own on first boot
    if ls ${IMAGE_ROOTFS}${sysconfdir}/ssh/ssh_host_*_key > /dev/null 2>&1; then
        bbfatal "WallyOS: private SSH host keys found in the image"
    fi
    # the sshd config sshd really runs (SSHD_OPTS -f in /etc/default/ssh, set by OE's read-only rootfs
    # hook) must allow the root key login; both configs are checked, whichever ends up used
    cfg=$(sed -n "s/^SSHD_OPTS=.*-f *\([^' \"]*\).*/\1/p" ${IMAGE_ROOTFS}${sysconfdir}/default/ssh | tail -n 1)
    for c in $cfg ${sysconfdir}/ssh/sshd_config ${sysconfdir}/ssh/sshd_config_readonly; do
        f=${IMAGE_ROOTFS}$c
        [ -f $f ] || bbfatal "WallyOS: $c missing"
        grep -q '^AuthorizedKeysFile.*/etc/ssh/authorized_keys' $f || bbfatal "WallyOS: $c lacks /etc/ssh/authorized_keys"
        grep -q '^PubkeyAcceptedKeyTypes +ssh-rsa' $f || bbfatal "WallyOS: $c lacks PubkeyAcceptedKeyTypes +ssh-rsa"
        grep -q '^HostKey /data/ssh/' $f || bbfatal "WallyOS: $c has no HostKey in /data/ssh"
    done
    # the firewall units must wait for the xtables lock (they start together at boot)
    for u in iptables ip6tables; do
        f=$(ls ${IMAGE_ROOTFS}${systemd_unitdir}/system/$u.service ${IMAGE_ROOTFS}${nonarch_libdir}/systemd/system/$u.service 2> /dev/null | head -n 1)
        [ -n "$f" ] || bbfatal "WallyOS: $u.service not found"
        # iptables-restore 1.8 (legacy) wants the seconds as their own argument: "-w 5". A bare "-w" eats the
        # rules file name as the seconds and fails (exit 2), so require the exact form for every restore line.
        grep -q "^ExecStart=/usr/sbin/$u-restore -w 5 /" $f || bbfatal "WallyOS: $u.service ExecStart is not '$u-restore -w 5 <rules>'"
        if grep -E "^Exec(Start|Reload)=/usr/sbin/$u-restore" $f | grep -v -q -- "-restore -w 5 /"; then
            bbfatal "WallyOS: $u.service has a restore line without '-w 5'"
        fi
        # and run the image's own $u-restore (under qemu) in test mode with the unit's exact arguments:
        # it must get past the option parsing ("line: 0" errors are bad options; in the build there is no
        # netfilter, so it then stops at line 1 when it touches the kernel)
        set -- $(grep '^ExecStart=' $f | sed 's/^ExecStart=//')
        bin=$1; shift
        args=""
        for a in "$@"; do case "$a" in /*) args="$args ${IMAGE_ROOTFS}$a" ;; *) args="$args $a" ;; esac; done
        real=${IMAGE_ROOTFS}$bin
        while [ -L "$real" ]; do
            t=$(readlink "$real"); case "$t" in /*) real=${IMAGE_ROOTFS}$t ;; *) real=$(dirname "$real")/$t ;; esac
        done
        err=$(XTABLES_LOCKFILE=${WORKDIR}/xtables.lock ${STAGING_BINDIR_NATIVE}/qemu-arm -L ${IMAGE_ROOTFS} -0 $(basename $bin) $real -t $args 2>&1 > /dev/null || true)
        if [ -n "$err" ] && ! echo "$err" | grep -q -E "Error occurred at line: [1-9]"; then
            bbfatal "WallyOS: $u.service arguments rejected by $u-restore (or it could not run): $err"
        fi
        bbnote "WallyOS: $u-restore accepts the unit's arguments ($(echo "$err" | head -n 1))"
    done
    [ -s ${IMAGE_ROOTFS}${sysconfdir}/ssh/authorized_keys ] || bbfatal "WallyOS: /etc/ssh/authorized_keys missing"
    # the login message says WallyOS and never shows WireOS or the internal 3.0.2.Nd
    m=${IMAGE_ROOTFS}${sbindir}/vector-motd
    grep -q '^NAME=WallyOS$' $m || bbfatal "WallyOS: the login message does not say WallyOS"
    ! grep -q -i 'wireos\|getprop ro.anki.version\|cfw.prettyname\|3\.0\.2' $m || bbfatal "WallyOS: the login message still shows WireOS or the internal version"

    if [ "${WALLY_SLIM_BUILD}" = "1" ]; then
        for f in btop htop strace gdbserver vim.tiny; do
            [ ! -e ${IMAGE_ROOTFS}${bindir}/$f ] || bbfatal "WallyOS: release image still has $f"
        done
        [ ! -e ${IMAGE_ROOTFS}${sysconfdir}/btop.conf ] || bbfatal "WallyOS: release image still has /etc/btop.conf"
        ! grep -q -E 'btop|vim' ${IMAGE_ROOTFS}${sysconfdir}/profile || bbfatal "WallyOS: /etc/profile still points at btop/vim"
        if find ${IMAGE_ROOTFS} -path ${IMAGE_ROOTFS}/anki -prune -o \( -name 'btop*' -o -name 'htop*' -o -name 'strace*' -o -name 'gdbserver*' -o -name 'vim*' -o -name 'libthread_db*' \) -print | grep -q .; then
            bbfatal "WallyOS: dev tool files left in the release image"
        fi
    fi
}
