# WallyOS: iptables.service and ip6tables.service start at the same moment early in boot and both take
# /run/xtables.lock; without -w the loser fails at once ("Can't lock /run/xtables.lock") and its
# rules are never loaded. -w waits for the lock.
do_install:append() {
    sed -i -E 's,^(Exec(Start|Reload)=/usr/sbin/ip6tables-restore) ,\1 -w ,' ${D}${systemd_unitdir}/system/ip6tables.service
    grep -q '^ExecStart=/usr/sbin/ip6tables-restore -w ' ${D}${systemd_unitdir}/system/ip6tables.service || bbfatal "ip6tables.service: ExecStart not changed"
}
