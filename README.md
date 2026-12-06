# ansible-hardening

[![CI](https://github.com/CrudeSalt38/ansible-hardening/actions/workflows/ci.yml/badge.svg)](https://github.com/CrudeSalt38/ansible-hardening/actions/workflows/ci.yml)

One Ansible playbook (`harden.yml`) that applies a baseline security configuration to Debian/Ubuntu servers, plus a script that proves the result and a CI pipeline that tests it on a real Ubuntu machine.

## What it configures
| Area | Setting |
|---|---|
| SSH | root login off, password login off, `MaxAuthTries 3`, X11 forwarding off, idle timeouts, login banner (as a drop-in in `sshd_config.d`, so the distro file is untouched) |
| Accounts | password max/min age and warning in `login.defs`, default `UMASK 027`, strict modes on `/etc/passwd`, `/etc/shadow`, etc. |
| Kernel | sysctl: reverse-path filter, no ICMP/source-route redirects, SYN cookies, ASLR, no core dumps for setuid |
| Filesystems | blocks loading of `cramfs`, `freevxfs`, `hfs`, `hfsplus`, `udf`, `usb-storage` |
| Updates | `unattended-upgrades` installed and enabled |

All values are variables at the top of the playbook. Tasks are tagged (`ssh`, `accounts`, `kernel`, `packages`).

## Use
```bash
pip install ansible-core ansible-lint
ansible-playbook harden.yml --check --diff       # dry run
ansible-playbook harden.yml                      # apply to localhost
ansible-playbook harden.yml --tags ssh           # only SSH
sudo ./verify.sh                                 # assert the result (12 checks)
```
For remote hosts, edit `inventory.ini`.

**Warning:** `ssh_password_authentication` defaults to `"no"`. Install your SSH key first or run with `-e ssh_password_authentication=yes`, otherwise you can lock yourself out.

## How it is tested (CI)
1. `yamllint -c yamllint.yaml .`, `ansible-playbook --syntax-check`, and `ansible-lint` (passes the `production` profile).
2. Apply on a fresh Ubuntu runner.
3. Run a second time and fail unless the result is `changed=0` (idempotence).
4. Run `verify.sh`, which reads the real system state, including `sshd -t` and `sshd -T`.

## Design notes and limitations
- Only `ansible.builtin` modules, so no extra collections to install.
- Handlers validate (`sshd -t`) before reloading sshd.
- Inspired by CIS benchmark ideas; it is **not** a full CIS implementation and has not been audited by a third party.
- No firewall or auditd rules yet (listed as next steps).

## Proof it works
- CI (badge above) applies the playbook on a fresh Ubuntu runner, requires a second run to report `changed=0`, then runs `verify.sh`.
- Second run on an Ubuntu 24.04 VM:
```
PLAY RECAP *****************************************************
localhost : ok=11  changed=0  unreachable=0  failed=0  skipped=0
```
- `verify.sh` (reads the real system state, including `sshd -T`):
```
PASS  sshd: root login disabled
PASS  sshd: MaxAuthTries 3
PASS  sshd: effective config valid
PASS  login.defs: PASS_MAX_DAYS 90
PASS  /etc/shadow mode 0640
PASS  sysctl: syncookies configured
PASS  modprobe: cramfs disabled
... (12 checks, all PASS)
```
