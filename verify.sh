#!/usr/bin/env bash
# verify.sh - assert the hardened state. Exit 1 if any check fails.
set -uo pipefail
fail=0
check() { # check <description> <command...>
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "PASS  $d"; else echo "FAIL  $d"; fail=1; fi
}
has() { grep -Eq "$1" "$2"; }

check "sshd: root login disabled"        has '^PermitRootLogin no$'           /etc/ssh/sshd_config.d/00-hardening.conf
check "sshd: MaxAuthTries 3"             has '^MaxAuthTries 3$'               /etc/ssh/sshd_config.d/00-hardening.conf
check "sshd: X11 forwarding off"         has '^X11Forwarding no$'             /etc/ssh/sshd_config.d/00-hardening.conf
check "sshd: effective config valid"     sshd -t
check "sshd: effective PermitRootLogin"  bash -c "sshd -T | grep -qi '^permitrootlogin no'"
check "login.defs: PASS_MAX_DAYS 90"     has '^PASS_MAX_DAYS[[:space:]]+90$'  /etc/login.defs
check "login.defs: UMASK 027"            has '^UMASK[[:space:]]+027$'         /etc/login.defs
check "/etc/shadow mode 0640"            bash -c "[ \"\$(stat -c %a /etc/shadow)\" = 640 ]"
check "sysctl: syncookies configured"    has '^net.ipv4.tcp_syncookies = 1$'  /etc/sysctl.d/99-hardening.conf
check "modprobe: cramfs disabled"        has '^install cramfs /bin/true$'     /etc/modprobe.d/99-hardening.conf
check "banner present"                   test -s /etc/issue.net
check "auto-upgrades enabled"            has 'Unattended-Upgrade "1"'         /etc/apt/apt.conf.d/20auto-upgrades
exit "$fail"
