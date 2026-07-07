# Ubuntu/Debian Scripts

Scripts in this folder are designed for Ubuntu, Debian, and Debian-based systems. They focus on practical maintenance checks while staying safe to run by default.

## Scripts

| Script | Description | Status |
| --- | --- | --- |
| `debian-health-check.sh` | Safe, read-only health check script for Ubuntu/Debian-based systems. | Available / Implemented |

## `debian-health-check.sh`

`debian-health-check.sh` collects common Ubuntu/Debian maintenance signals and prints clear follow-up recommendations. It checks system information, active kernel modules status, APT updates from current package lists, reboot-required status, package health, disk usage, APT cache size, failed systemd units, journal errors from the current boot, and `fstrim.timer` status.

The script does not modify the system and does not run `apt update` automatically.

## Usage

Run from this directory:

```bash
./debian-health-check.sh
./debian-health-check.sh --all
./debian-health-check.sh --updates
./debian-health-check.sh --disk
./debian-health-check.sh --journal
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

## Safety

The script is read-only. It does not upgrade packages, remove packages, clean caches, repair packages, alter services, edit configuration files, or change system settings. It only prints diagnostics and manual recommendations.

See `../../../docs/debian-health-check.md` for detailed documentation.
