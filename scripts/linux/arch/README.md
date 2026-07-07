# Arch Linux Scripts

Scripts in this folder are designed for Arch Linux and Arch-based systems. They focus on practical maintenance checks while staying safe to run by default.

## Scripts

| Script | Description | Status |
| --- | --- | --- |
| `arch-health-check.sh` | Safe, read-only health check script for Arch Linux systems. | Available / Implemented |

## `arch-health-check.sh`

`arch-health-check.sh` collects common Arch Linux maintenance signals and prints clear follow-up recommendations. It checks system information, active kernel modules status, official repository updates, AUR updates, orphan packages, disk usage, pacman cache size, failed systemd units, journal errors from the current boot, and `fstrim.timer` status.

## Usage

Run from this directory:

```bash
./arch-health-check.sh
./arch-health-check.sh --all
./arch-health-check.sh --updates
./arch-health-check.sh --disk
./arch-health-check.sh --journal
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

## Optional Dependencies

| Tool | Used For |
| --- | --- |
| `pacman-contrib` | Provides `checkupdates` and `paccache`. |
| `yay` or `paru` | Enables AUR update checks. |

Missing optional tools are handled gracefully. The script prints a message and skips the related check when an optional dependency is not available.

## Safety

The script is read-only. It does not upgrade packages, remove packages, clean caches, alter services, edit configuration files, or change system settings. It only prints diagnostics and manual recommendations.

See `../../../docs/arch-health-check.md` for detailed documentation.
