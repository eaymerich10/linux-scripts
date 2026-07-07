#!/usr/bin/env bash

set -u

SCRIPT_NAME="debian-health-check"
VERSION="0.1.0"

if [ -t 1 ]; then
    GREEN="\033[0;32m"
    YELLOW="\033[1;33m"
    RED="\033[0;31m"
    BLUE="\033[0;34m"
    NC="\033[0m"
else
    GREEN=""
    YELLOW=""
    RED=""
    BLUE=""
    NC=""
fi

OK_COUNT=0
WARN_COUNT=0
ERROR_COUNT=0

ok() {
    OK_COUNT=$((OK_COUNT + 1))
    echo -e "${GREEN}[OK]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

warn() {
    WARN_COUNT=$((WARN_COUNT + 1))
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    ERROR_COUNT=$((ERROR_COUNT + 1))
    echo -e "${RED}[ERROR]${NC} $1"
}

section() {
    echo
    echo -e "${BLUE}========== $1 ==========${NC}"
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

show_help() {
    cat << EOF
$SCRIPT_NAME v$VERSION

A safe read-only health check script for Ubuntu/Debian-based systems.

Usage:
    $SCRIPT_NAME [options]

Options:
    -h, --help       Show this help message
    -v, --version    Show script version
    -s, --system     Show system information
    -k, --kernel     Check active kernel modules status
    -u, --updates    Check for pending APT updates
    -r, --reboot     Check whether a reboot is required
    -p, --packages   Check package health
    -d, --disk       Check disk usage
    -c, --cache      Check APT cache size
    -f, --failed     Check for failed systemd units
    -j, --journal    Check journal errors from current boot
    -t, --trim       Check fstrim.timer status
    -a, --all        Run all checks (default)

Checks:
    - System information
    - Active kernel modules status
    - Pending APT updates
    - Reboot required status
    - Held, broken, or unconfigured packages
    - Disk usage
    - APT cache size
    - Failed systemd units
    - Journal errors
    - TRIM timer status

Safety:
    This script is read-only. It does not modify your system.
    It does not run apt update automatically.
EOF
}

show_version() {
    echo "$SCRIPT_NAME v$VERSION"
}

show_summary() {
    section "Summary"
    info "OK: $OK_COUNT"
    info "Warnings: $WARN_COUNT"
    info "Errors: $ERROR_COUNT"
}

check_system_info() {
    section "System Information"

    info "Hostname: $(hostname)"
    info "Kernel: $(uname -r)"
    info "Uptime: $(uptime -p)"
    info "Current User: $(whoami)"

    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        info "Distribution: ${PRETTY_NAME:-Unknown}"
        info "Distribution ID: ${ID:-Unknown}"
        info "Distribution Version: ${VERSION_ID:-Unknown}"
    else
        warn "/etc/os-release is not readable. Distribution information unavailable."
    fi

    ok "System information collected successfully."
}

check_kernel_module_status() {
    section "Kernel/Module Status"

    local active_kernel
    local active_modules_dir
    local installed_modules

    active_kernel="$(uname -r)"
    active_modules_dir="/lib/modules/$active_kernel"
    installed_modules="$(ls -1 /lib/modules/ 2>/dev/null || true)"

    info "Active kernel: $active_kernel"
    info "Expected modules directory: $active_modules_dir"

    if [[ -z "$installed_modules" ]]; then
        error "No kernel modules directories found in /lib/modules."
        warn "Your system may have a broken or incomplete kernel installation."
        return
    fi

    if [[ ! -d "$active_modules_dir" ]]; then
        error "Modules directory for the active kernel was not found."
        warn "Active kernel: $active_kernel"
        warn "Available modules:"
        echo "$installed_modules"
        warn "This usually happens after a kernel update without rebooting."
        warn "Reboot your system, or reinstall the matching kernel package if the issue persists."
        return
    fi

    ok "Modules directory exists for the active kernel."
}

check_updates() {
    section "APT Updates"

    local updates
    local update_count

    if ! command_exists apt; then
        error "apt command not found. Cannot check for pending APT updates."
        return
    fi

    updates="$(apt list --upgradable 2>/dev/null | grep -v '^Listing' || true)"

    if [[ -z "$updates" ]]; then
        ok "No pending APT updates found from current package lists."
        info "This check does not run apt update automatically."
        return
    fi

    update_count="$(echo "$updates" | wc -l)"

    warn "$update_count APT update(s) pending from current package lists."
    echo "$updates"
    info "This check does not run apt update automatically."
    info "Refresh package lists manually if needed:"
    info "sudo apt update"
}

check_reboot_required() {
    section "Reboot Required"

    if [[ ! -e /var/run/reboot-required ]]; then
        ok "No reboot-required marker found."
        return
    fi

    warn "A reboot is required."

    if [[ -r /var/run/reboot-required.pkgs ]]; then
        info "Packages requesting reboot:"
        cat /var/run/reboot-required.pkgs
    fi
}

check_package_health() {
    section "Package Health"

    check_held_packages
    check_broken_packages
}

check_held_packages() {
    section "Held Packages"

    local held_packages
    local held_count

    if ! command_exists apt-mark; then
        error "apt-mark command not found. Cannot check held packages."
        return
    fi

    held_packages="$(apt-mark showhold 2>/dev/null || true)"

    if [[ -z "$held_packages" ]]; then
        ok "No held packages found."
        return
    fi

    held_count="$(echo "$held_packages" | wc -l)"

    warn "$held_count held package(s) found."
    echo "$held_packages"
    info "Review held packages manually before changing them."
}

check_broken_packages() {
    section "Broken or Unconfigured Packages"

    local dpkg_output

    if ! command_exists dpkg; then
        error "dpkg command not found. Cannot check package configuration state."
        return
    fi

    dpkg_output="$(dpkg -C 2>&1 || true)"

    if [[ -z "$dpkg_output" ]]; then
        ok "No broken or unconfigured packages reported by dpkg."
        return
    fi

    warn "dpkg reported package configuration issues."
    echo "$dpkg_output"
    info "Review the output manually. This script does not run dpkg --configure or apt fixes."
}

check_disk_usage() {
    section "Disk Usage"

    info "Disk usage overview:"
    df -h -x tmpfs -x devtmpfs

    check_filesystem_usage "/" "Root"
    check_filesystem_usage "/home" "Home"
}

check_filesystem_usage() {
    local path="$1"
    local label="$2"
    local usage

    if [[ ! -e "$path" ]]; then
        warn "$label path does not exist: $path"
        return
    fi

    usage="$(df -P "$path" 2>/dev/null | awk 'NR==2 {gsub("%", "", $5); print $5}' || true)"

    if [[ -z "$usage" ]]; then
        error "Failed to retrieve disk usage for $label."
        return
    fi

    if [[ "$usage" -ge 90 ]]; then
        error "$label filesystem usage is critical: ${usage}%."
    elif [[ "$usage" -ge 80 ]]; then
        warn "$label filesystem usage is high: ${usage}%."
    else
        ok "$label filesystem usage is normal: ${usage}%."
    fi
}

check_apt_cache_size() {
    section "APT Cache Size"

    local cache_size

    local cache_dir="/var/cache/apt/archives"

    if [[ ! -d "$cache_dir" ]]; then
        warn "APT cache directory does not exist: $cache_dir"
        return
    fi

    cache_size="$(du -sh "$cache_dir" 2>/dev/null | awk '{print $1}' || true)"

    if [[ -z "$cache_size" ]]; then
        error "Failed to determine APT cache size."
        return
    fi

    info "APT cache size: $cache_size"
    info "Manual cleanup command, after review:"
    info "sudo apt clean"
}

check_failed_systemd_units() {
    section "Failed systemd Units"

    local failed_units
    local failed_count

    if ! command_exists systemctl; then
        error "systemctl command not found. Cannot check for failed systemd units."
        return
    fi

    failed_units="$(systemctl --failed --no-legend --no-pager 2>/dev/null || true)"

    if [[ -z "$failed_units" ]]; then
        ok "No failed systemd units."
        return
    fi

    failed_count="$(echo "$failed_units" | wc -l)"
    error "Failed systemd units detected: $failed_count"
    echo "$failed_units"
    info "Inspect failed units with:"
    info "systemctl status <unit_name>"
}

check_journal_errors() {
    section "Journal Errors"

    local journal_errors
    local journal_error_count

    if ! command_exists journalctl; then
        error "journalctl command not found. Cannot check journal logs."
        return
    fi

    journal_errors="$(journalctl -q -p 3 -xb --no-pager 2>/dev/null || true)"

    if [[ -z "$journal_errors" ]]; then
        ok "No journal errors found in current boot."
        return
    fi

    journal_error_count="$(echo "$journal_errors" | wc -l)"

    warn "$journal_error_count journal error line(s) found in current boot."
    info "Showing latest 30 lines:"
    echo "$journal_errors" | tail -n 30
    info "Inspect all current boot errors with:"
    info "journalctl -q -p 3 -xb --no-pager"
}

check_trim_timer_status() {
    section "TRIM Timer Status"

    local enabled_state
    local active_state

    if ! command_exists systemctl; then
        error "systemctl command not found. Cannot check fstrim.timer status."
        return
    fi

    if ! systemctl list-unit-files fstrim.timer --no-legend --no-pager 2>/dev/null | grep -q "fstrim.timer"; then
        warn "fstrim.timer was not found on this system."
        info "TRIM support is usually provided by util-linux on Ubuntu/Debian-based systems."
        return
    fi

    enabled_state="$(systemctl is-enabled fstrim.timer 2>/dev/null || true)"
    active_state="$(systemctl is-active fstrim.timer 2>/dev/null || true)"

    info "fstrim.timer enabled state: $enabled_state"
    info "fstrim.timer active state: $active_state"

    if [[ "$enabled_state" == "enabled" && "$active_state" == "active" ]]; then
        ok "fstrim.timer is enabled and active."
        return
    fi

    if [[ "$enabled_state" == "enabled" ]]; then
        warn "fstrim.timer is enabled but not currently active."
        info "You can start it manually with:"
        info "sudo systemctl start fstrim.timer"
        return
    fi

    warn "fstrim.timer is not enabled."
    info "You can enable periodic TRIM manually with:"
    info "sudo systemctl enable --now fstrim.timer"
}

main() {
    section "Ubuntu/Debian Health Check"
    info "Starting read-only system diagnostics..."

    check_system_info
    check_kernel_module_status
    check_updates
    check_reboot_required
    check_package_health
    check_disk_usage
    check_apt_cache_size
    check_failed_systemd_units
    check_journal_errors
    check_trim_timer_status
    show_summary
}

case "${1:-}" in
    -h|--help)
        show_help
        exit 0
        ;;
    -v|--version)
        show_version
        exit 0
        ;;
    -s|--system)
        check_system_info
        show_summary
        exit 0
        ;;
    -k|--kernel)
        check_kernel_module_status
        show_summary
        exit 0
        ;;
    -u|--updates)
        check_updates
        show_summary
        exit 0
        ;;
    -r|--reboot)
        check_reboot_required
        show_summary
        exit 0
        ;;
    -p|--packages)
        check_package_health
        show_summary
        exit 0
        ;;
    -d|--disk)
        check_disk_usage
        show_summary
        exit 0
        ;;
    -c|--cache)
        check_apt_cache_size
        show_summary
        exit 0
        ;;
    -f|--failed)
        check_failed_systemd_units
        show_summary
        exit 0
        ;;
    -j|--journal)
        check_journal_errors
        show_summary
        exit 0
        ;;
    -t|--trim)
        check_trim_timer_status
        show_summary
        exit 0
        ;;
    -a|--all)
        main
        exit 0
        ;;
    "")
        main
        exit 0
        ;;
    *)
        error "Unknown option: $1"
        echo
        show_help
        exit 1
        ;;
esac
