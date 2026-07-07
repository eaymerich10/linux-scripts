# Arch Health Check

## Purpose

`arch-health-check.sh` is a safe, read-only health check script for Arch Linux and Arch-based systems. It helps users identify common maintenance issues without changing packages, deleting files, cleaning caches, altering services, or modifying system settings.

The script prints diagnostics, warnings, and manual follow-up recommendations.

## Features

- System information summary.
- Active kernel modules status.
- Official repository update check.
- AUR update check using `yay` or `paru`.
- Orphan package check.
- Disk usage check for `/` and `/home`.
- Pacman cache size check.
- Failed systemd unit check.
- Critical journal error check for the current boot.
- `fstrim.timer` status check.

## Installation / Location

The script is located at:

```text
scripts/linux/arch/arch-health-check.sh
```

From the repository root, run it with:

```bash
./scripts/linux/arch/arch-health-check.sh
```

From the script directory, run it with:

```bash
./arch-health-check.sh
```

## Usage

Run all checks:

```bash
./scripts/linux/arch/arch-health-check.sh
./scripts/linux/arch/arch-health-check.sh --all
```

Run selected checks:

```bash
./scripts/linux/arch/arch-health-check.sh --updates
./scripts/linux/arch/arch-health-check.sh --disk
./scripts/linux/arch/arch-health-check.sh --journal
```

## Options

| Option | Description |
| --- | --- |
| `-h`, `--help` | Show help message. |
| `-v`, `--version` | Show script version. |
| `-s`, `--system` | Show system information. |
| `-k`, `--kernel` | Check active kernel modules status. |
| `-u`, `--updates` | Check official repository and AUR updates. |
| `-o`, `--orphans` | Check for orphan packages. |
| `-d`, `--disk` | Check disk usage. |
| `-c`, `--cache` | Check pacman cache size. |
| `-f`, `--failed` | Check failed systemd units. |
| `-j`, `--journal` | Check critical journal errors from the current boot. |
| `-t`, `--trim` | Check `fstrim.timer` status. |
| `-a`, `--all` | Run all checks. |

## Check Details

### System Information

Prints hostname, active kernel version, uptime, and current user.

### Active Kernel Modules Status

Checks whether `/lib/modules/$(uname -r)` exists for the active kernel. This can detect a common post-update state where the running kernel no longer matches the installed module directory and a reboot may be needed.

### Official Repository Updates

Uses `checkupdates` when available to list pending official repository updates without upgrading packages. The command is bounded by a timeout when `timeout` is available.

### AUR Updates

Checks pending AUR updates with `yay` when available, otherwise with `paru`. If neither helper is available, the check is skipped with an informational message.

### Orphan Packages

Uses `pacman -Qdtq` to list packages installed as dependencies that are no longer required. The script only reports them; review the list before removing anything.

### Disk Usage

Prints a disk usage overview and reports whether `/` and `/home` are within normal, high, or critical usage thresholds.

### Pacman Cache Size

Reports the size of `/var/cache/pacman/pkg` and indicates whether `paccache` is available for manual cleanup.

### Failed systemd Units

Uses `systemctl --failed` to report failed systemd units and suggests inspecting them manually.

### Journal Errors

Uses `journalctl -q -p 3 -xb --no-pager` to report critical errors from the current boot. Only the latest 30 lines are shown in the script output.

### TRIM Timer Status

Checks whether `fstrim.timer` exists, whether it is enabled, and whether it is active.

## Optional Dependencies

| Tool or Package | Used For |
| --- | --- |
| `pacman-contrib` | Provides `checkupdates` for official update checks and `paccache` for cache cleanup recommendations. |
| `yay` | Preferred AUR helper for AUR update checks. |
| `paru` | Fallback AUR helper when `yay` is not available. |

Missing optional tools are handled gracefully. The script prints an informational message and continues with the remaining checks.

## Safety Notes

`arch-health-check.sh` is intentionally read-only. It does not run package upgrades, remove packages, clean caches, enable services, start services, edit configuration files, or change system settings.

Recommended commands printed by the script are for manual review and execution by the user.

## Troubleshooting

If `checkupdates` times out, it may be due to slow mirrors, network issues, DNS problems, or temporary repository issues. Try running `checkupdates` manually later.

If AUR checks are skipped, install or configure `yay` or `paru`.

If journal errors are shown, inspect them manually with:

```bash
journalctl -q -p 3 -xb --no-pager
```

If failed systemd units are found, inspect them manually with:

```bash
systemctl status <unit_name>
```

If orphan packages are found, review them before removing anything. Some packages may still be intentionally installed even if pacman marks them as orphans.
