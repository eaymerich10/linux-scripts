#!/usr/bin/env bash

set -u

SCRIPT_NAME="arch-health-check"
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

A safe read-only health check script for Arch Linux systems.

Usage:
    $SCRIPT_NAME [options]

Options:
    -h, --help       Show this help message
    -v, --version    Show script version
    -s, --system     Show system information
    -k, --kernel     Check active kernel modules status
    -u, --updates    Check for pending official and AUR updates
    -o, --orphans    Check for orphan packages
    -d, --disk       Check disk usage
    -c, --cache      Check pacman cache size
    -f, --failed     Check for failed systemd units
    -j, --journal    Check critical journal errors from current boot
    -t, --trim       Check fstrim.timer status
    -a, --all        Run all checks (default)

Checks:
    - System information
    - Active kernel modules status
    - Pending official and AUR updates
    - Orphan packages
    - Disk usage
    - Pacman cache size
    - Failed systemd units
    - Journal errors
    - TRIM timer status

Safety:
    This script is read-only. It does not modify your system.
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

    local newest_modules
    newest_modules="$(echo "$installed_modules" | sort -V | tail -n 1)"

    if [[ "$newest_modules" != "$active_kernel" ]]; then
        info "Latest modules directory found: $newest_modules"
        info "This is not necessarily a problem if you use multiple kernels."
        info "If you recently updated the kernel, a reboot may be recommended."
    fi
}

check_updates() {
    section "Updates"

    check_official_updates
    check_aur_updates
}

check_official_updates() {
    section "Official Repository Updates"
    
    local updates
    local update_count
    local exit_code

    if ! command_exists checkupdates; then
        warn "checkupdates command not found."
        info "Install pacman-contrib to enable this check:"
        info "sudo pacman -S pacman-contrib"
        return
    fi

    # Keep repository checks bounded; checkupdates may return 2 when no updates exist.
    if command_exists timeout; then
        updates="$(timeout 20s checkupdates 2>/dev/null)"
        exit_code=$?

        if [[ "$exit_code" -eq 124 ]]; then
            warn "checkupdates timed out after 20 seconds."
            info "This may indicate slow mirrors, network issues, DNS problems, or temporary repository problems."
            return
        fi

        if [[ "$exit_code" -eq 2 && -z "$updates" ]]; then
            ok "No official repository updates pending."
            return
        fi

        if [[ "$exit_code" -ne 0 ]]; then
            warn "checkupdates finished with exit code $exit_code."
            info "Try running it manually:"
            info "checkupdates"
            return
        fi
    else
        warn "timeout command not found. Running checkupdates without timeout."
        updates="$(checkupdates 2>/dev/null || true)"
    fi

    if [[ -z "$updates" ]]; then
        ok "No official repository updates pending."
        return
    fi

    update_count="$(echo "$updates" | wc -l)"

    warn "$update_count official repository update(s) pending."
    echo "$updates"
}

check_aur_updates() {
    section "AUR Updates"

    local aur_updates
    local aur_update_count
    local aur_helper

    # Prefer yay, but support paru without duplicating the update-check command.
    if command_exists yay; then
        aur_helper="yay"
    elif command_exists paru; then
        aur_helper="paru"
    else
        info "No supported AUR helper found. Supported helpers: yay, paru."
        return
    fi

    aur_updates="$("$aur_helper" -Qua 2>/dev/null || true)"

    if [[ -z "$aur_updates" ]]; then
        ok "No AUR updates pending."
        return
    fi

    aur_update_count="$(echo "$aur_updates" | wc -l)"

    warn "$aur_update_count AUR update(s) pending using $aur_helper."
    echo "$aur_updates"
}

check_orphan_packages() {
    section "Orphan Packages"

    local orphan_packages
    local orphan_count

    if ! command_exists pacman; then
        error "pacman command not found. Cannot check for orphan packages."
        return
    fi

    orphan_packages="$(pacman -Qdtq 2>/dev/null || true)"
    
    if [[ -z "$orphan_packages" ]]; then
        ok "No orphan packages found."
        return
    fi

    orphan_count="$(echo "$orphan_packages" | wc -l)"

    warn "$orphan_count orphan package(s) found."
    echo "$orphan_packages"
    warn "Review these packages before removing anything."
    info "Manual removal command, after review:"
    info "sudo pacman -Rns \$(pacman -Qdtq)"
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

check_pacman_cache_size() {
    section "Pacman Cache Size"

    local cache_size
    
    if [[ ! -d "/var/cache/pacman/pkg" ]]; then
        warn "Pacman cache directory does not exist."
        return
    fi

    cache_size="$(du -sh /var/cache/pacman/pkg 2>/dev/null | awk '{print $1}' || true)"

    if [[ -z "$cache_size" ]]; then
        error "Failed to determine pacman cache size."
        return
    fi

    info "Pacman cache size: $cache_size"

    if command_exists paccache; then
        ok "paccache is available."
        info "You can manually clean old package versions with:"
        info "sudo paccache -r"
    else
        info "paccache command not found."
        info "Install pacman-contrib to use paccache:"
        info "sudo pacman -S pacman-contrib"
    fi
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
    else
        failed_count="$(echo "$failed_units" | wc -l)"
        error "Failed systemd units detected: $failed_count"
        echo "$failed_units"       
        info "Inspect failed units with:"
        info "systemctl status <unit_name>"
    fi
}

check_journal_errors() {
    section "Journal Errors"

    local journal_errors
    local journal_error_count

    if ! command_exists journalctl; then
        error "journalctl command not found. Cannot check journal logs."
        return
    fi

    # Quiet mode avoids counting journalctl header lines as errors.
    journal_errors="$(journalctl -q -p 3 -xb --no-pager 2>/dev/null || true)"

    if [[ -z "$journal_errors" ]]; then
        ok "No critical journal errors found in current boot."
        return
    fi

    journal_error_count="$(echo "$journal_errors" | wc -l)"

    warn "$journal_error_count critical journal error line(s) found in current boot."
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
        info "TRIM support is usually provided by util-linux on Arch Linux."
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
    info "You can enable periodic TRIM with:"
    info "sudo systemctl enable --now fstrim.timer"
}

main() {
    section "Arch Linux Health Check"
    info "Starting read-only system diagnostics..."

    check_system_info
    check_kernel_module_status
    check_updates
    check_orphan_packages
    check_disk_usage
    check_pacman_cache_size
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
    -o|--orphans)
        check_orphan_packages
        show_summary
        exit 0
        ;;
    -d|--disk)
        check_disk_usage
        show_summary
        exit 0
        ;;
    -c|--cache)
        check_pacman_cache_size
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
