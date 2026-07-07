# Ubuntu/Debian Health Check

## Purpose

`debian-health-check.sh` is a safe, read-only health check script for Ubuntu, Debian, and Debian-based systems. It helps users identify common maintenance issues without changing packages, deleting files, cleaning caches, repairing package state, altering services, or modifying system settings.

The script prints diagnostics, warnings, and manual follow-up recommendations.

## Features

- System information summary.
- Active kernel modules status.
- APT update check using the current package lists.
- Reboot-required marker check.
- Held package check.
- Broken or unconfigured package check.
- Disk usage check for `/` and `/home`.
- APT cache size check.
- Failed systemd unit check.
- Journal error check for the current boot.
- `fstrim.timer` status check.

## Installation / Location

The script is located at:

```text
scripts/linux/debian/debian-health-check.sh
```

From the repository root, run it with:

```bash
./scripts/linux/debian/debian-health-check.sh
```

From the script directory, run it with:

```bash
./debian-health-check.sh
```

## Usage

Run all checks:

```bash
./scripts/linux/debian/debian-health-check.sh
./scripts/linux/debian/debian-health-check.sh --all
```

Run selected checks:

```bash
./scripts/linux/debian/debian-health-check.sh --updates
./scripts/linux/debian/debian-health-check.sh --packages
./scripts/linux/debian/debian-health-check.sh --journal
```

## Options

| Option | Description |
| --- | --- |
| `-h`, `--help` | Show help message. |
| `-v`, `--version` | Show script version. |
| `-s`, `--system` | Show system information. |
| `-k`, `--kernel` | Check active kernel modules status. |
| `-u`, `--updates` | Check for pending APT updates. |
| `-r`, `--reboot` | Check whether a reboot is required. |
| `-p`, `--packages` | Check package health. |
| `-d`, `--disk` | Check disk usage. |
| `-c`, `--cache` | Check APT cache size. |
| `-f`, `--failed` | Check failed systemd units. |
| `-j`, `--journal` | Check journal errors from the current boot. |
| `-t`, `--trim` | Check `fstrim.timer` status. |
| `-a`, `--all` | Run all checks. |

## Check Details

### System Information

Prints hostname, active kernel version, uptime, current user, and distribution details from `/etc/os-release` when available.

### Active Kernel Modules Status

Checks whether `/lib/modules/$(uname -r)` exists for the active kernel. This can detect a common post-update state where the running kernel no longer matches the installed module directory and a reboot may be needed.

### APT Updates

Uses `apt list --upgradable` to list pending updates from the currently available package lists. The script ignores the `Listing...` header and counts package lines only.

The script does not run `apt update` automatically. If you want fresh package metadata, run it manually:

```bash
sudo apt update
```

### Reboot Required

Checks `/var/run/reboot-required`. If present, the script warns that a reboot is required. If `/var/run/reboot-required.pkgs` is readable, it prints the packages that requested the reboot.

### Package Health

Uses `apt-mark showhold` to report held packages.

Uses `dpkg -C` to report broken or unconfigured packages. The script only reports package state and does not run `dpkg --configure`, `apt --fix-broken install`, or any repair command automatically.

### Disk Usage

Prints a disk usage overview with `df -h -x tmpfs -x devtmpfs` and reports whether `/` and `/home` are within normal, high, or critical usage thresholds.

### APT Cache Size

Reports the size of `/var/cache/apt/archives` with `du -sh`. If cleanup is desired, review and run this command manually:

```bash
sudo apt clean
```

### Failed systemd Units

Uses `systemctl --failed --no-legend --no-pager` to report failed systemd units and suggests inspecting them manually.

### Journal Errors

Uses `journalctl -q -p 3 -xb --no-pager` to report errors from the current boot. Only the latest 30 lines are shown in the script output.

### TRIM Timer Status

Checks whether `fstrim.timer` exists, whether it is enabled, and whether it is active. If it is disabled, the script prints a manual recommendation only.

## Safety Notes

`debian-health-check.sh` is intentionally read-only. It does not run `apt upgrade`, `apt autoremove`, `apt clean`, `dpkg --configure`, package repair commands, remove packages, enable services, start services, edit configuration files, or change system settings.

Recommended commands printed by the script are for manual review and execution by the user.

## Troubleshooting

If APT updates look stale, refresh package lists manually with:

```bash
sudo apt update
```

If journal errors are shown, inspect them manually with:

```bash
journalctl -q -p 3 -xb --no-pager
```

If failed systemd units are found, inspect them manually with:

```bash
systemctl status <unit_name>
```

If package health issues are reported, review the `dpkg -C` output before running any repair command.
