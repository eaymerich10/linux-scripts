# Linux Utils Scripts

A collection of practical, safe, community-friendly scripts for Linux users, developers, sysadmins, and people learning automation.

This repository is intended to grow into a useful set of scripts for Linux maintenance, development workflows, security utilities, Docker, Git, and general productivity. Scripts should be easy to read, documented, and safe to run by default.

## Project Principles

- Safe by default
- Readable code
- Minimal dependencies
- Clear documentation
- No destructive actions without confirmation
- Useful for real daily workflows

## Repository Structure

```text
.
├── README.md
├── LICENSE
├── CONTRIBUTING.md
├── install.sh
├── scripts/
│   ├── linux/
│   │   ├── arch/
│   │   │   ├── README.md
│   │   │   └── arch-health-check.sh
│   │   ├── debian/
│   │   │   ├── README.md
│   │   │   └── debian-health-check.sh
│   │   ├── common/
│   │   │   └── README.md
│   │   └── README.md
│   ├── git/
│   │   └── README.md
│   ├── docker/
│   │   └── README.md
│   ├── security/
│   │   └── README.md
│   ├── utilities/
│   │   └── README.md
│   ├── sys-info.sh
│   ├── universal-usb-booter.sh
│   └── yt-dlp-downloader.sh
├── docs/
│   ├── README.md
│   ├── arch-health-check.md
│   └── debian-health-check.md
└── examples/
    └── README.md
```

Existing scripts that predate this structure are currently preserved directly under `scripts/`. They may be categorized later after review.

## Scripts

| Script | Description | Status |
| --- | --- | --- |
| `scripts/linux/arch/arch-health-check.sh` | Safe, read-only Arch Linux health check script covering system information, active kernel modules status, official repository updates, AUR updates using `yay` or `paru`, orphan packages, disk usage, pacman cache size, failed systemd units, journal errors from current boot, and `fstrim.timer` status. | Available / Implemented |
| `scripts/linux/debian/debian-health-check.sh` | Safe, read-only Ubuntu/Debian health check script covering system information, active kernel modules status, APT updates, reboot-required status, package health, disk usage, APT cache size, failed systemd units, journal errors from current boot, and `fstrim.timer` status. | Available / Implemented |

Health check scripts follow the repository safety principle: they report health information and recommendations, but do not modify the system.

## Contributing

Contributions are welcome. Please read `CONTRIBUTING.md` before submitting scripts, fixes, or documentation improvements.

Good contributions should be safe by default, documented, easy to review, and useful for real workflows.

## License

This project is licensed under the MIT License. See `LICENSE` for details.
