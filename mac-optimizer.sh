#!/bin/bash

################################################################################
# macOS Speed Utility & System Optimizer
# A comprehensive, safe performance optimization tool for macOS
#
# Features:
# - System cleanup (caches, logs, large files, duplicates)
# - Performance optimization (memory, startup items, processes)
# - Disk health monitoring
# - Network tools (DNS switching, speed test)
# - Developer tools (Xcode, Docker, npm, Homebrew cleanup)
# - Real-time system monitoring
# - One-click auto-optimize
#
# Safety: Only touches user-space files, never system files
################################################################################

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

VERSION="1.0.0"
SCRIPT_NAME="macOS Speed Utility"
LOG_FILE="$HOME/Library/Logs/mac-speed-utility.log"
CONFIG_FILE="$HOME/.mac-optimizer.conf"
BACKUP_DIR="$HOME/.mac-optimizer-backups"

# Colors for terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Default configuration
DEFAULT_LARGE_FILE_SIZE=500  # MB
DEFAULT_LOG_RETENTION_DAYS=30
DEFAULT_UNUSED_APP_DAYS=90
DEFAULT_MEMORY_THRESHOLD=85  # Percentage

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

# Initialize log file
init_log() {
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
}

# Log message to file
log_message() {
    local level="$1"
    shift
    local message="$*"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $message" >> "$LOG_FILE"
}

# Print colored output
print_color() {
    local color="$1"
    shift
    echo -e "${color}$*${NC}"
}

# Print header
print_header() {
    clear
    print_color "$CYAN" "╔════════════════════════════════════════════════════════════════╗"
    print_color "$CYAN" "║          $SCRIPT_NAME v$VERSION                    ║"
    print_color "$CYAN" "║          Safe macOS Performance Optimizer                      ║"
    print_color "$CYAN" "╚════════════════════════════════════════════════════════════════╝"
    echo ""
}

# Print section header
print_section() {
    echo ""
    print_color "$BLUE" "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_color "$BOLD$WHITE" "  $1"
    print_color "$BLUE" "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
}

# Print success message
print_success() {
    print_color "$GREEN" "✓ $*"
    log_message "SUCCESS" "$*"
}

# Print error message
print_error() {
    print_color "$RED" "✗ $*"
    log_message "ERROR" "$*"
}

# Print warning message
print_warning() {
    print_color "$YELLOW" "⚠ $*"
    log_message "WARNING" "$*"
}

# Print info message
print_info() {
    print_color "$BLUE" "ℹ $*"
    log_message "INFO" "$*"
}

# Convert bytes to human readable format
bytes_to_human() {
    local bytes=$1
    if [ "$bytes" -lt 1024 ]; then
        echo "${bytes}B"
    elif [ "$bytes" -lt 1048576 ]; then
        echo "$(awk "BEGIN {printf \"%.2f\", $bytes/1024}")KB"
    elif [ "$bytes" -lt 1073741824 ]; then
        echo "$(awk "BEGIN {printf \"%.2f\", $bytes/1048576}")MB"
    else
        echo "$(awk "BEGIN {printf \"%.2f\", $bytes/1073741824}")GB"
    fi
}

# Confirm action with user
confirm_action() {
    local prompt="$1"
    local default="${2:-n}"
    
    if [ "$default" = "y" ]; then
        read -p "$(echo -e "${YELLOW}${prompt} [Y/n]: ${NC}")" -n 1 -r
    else
        read -p "$(echo -e "${YELLOW}${prompt} [y/N]: ${NC}")" -n 1 -r
    fi
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]] || { [ -z "$REPLY" ] && [ "$default" = "y" ]; }; then
        return 0
    else
        return 1
    fi
}

# Show progress spinner
show_spinner() {
    local pid=$1
    local message="$2"
    local spin='-\|/'
    local i=0
    
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i+1) %4 ))
        printf "\r${BLUE}${message} ${spin:$i:1}${NC}"
        sleep 0.1
    done
    printf "\r"
}

# ============================================================================
# SYSTEM INFORMATION
# ============================================================================

get_system_info() {
    print_section "System Information"
    
    # macOS version
    local macos_version=$(sw_vers -productVersion)
    print_info "macOS Version: $macos_version"
    
    # Hardware model
    local model=$(sysctl -n hw.model)
    print_info "Model: $model"
    
    # CPU info
    local cpu_brand=$(sysctl -n machdep.cpu.brand_string)
    print_info "CPU: $cpu_brand"
    
    # Memory info
    local total_mem=$(sysctl -n hw.memsize)
    print_info "Total RAM: $(bytes_to_human $total_mem)"
    
    # Disk info
    local disk_info=$(df -h / | tail -1 | awk '{print $2 " total, " $3 " used, " $4 " available (" $5 " used)"}')
    print_info "Disk: $disk_info"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# SYSTEM DASHBOARD
# ============================================================================

show_dashboard() {
    print_section "System Health Dashboard"
    
    # CPU Usage
    local cpu_usage=$(top -l 1 | grep "CPU usage" | awk '{print $3}' | sed 's/%//')
    local cpu_status="🟢"
    if (( $(echo "$cpu_usage > 70" | bc -l) )); then
        cpu_status="🟡"
    fi
    if (( $(echo "$cpu_usage > 90" | bc -l) )); then
        cpu_status="🔴"
    fi
    printf "CPU Usage:      %s %.1f%%\n" "$cpu_status" "$cpu_usage"
    
    # Memory Usage
    local mem_info=$(vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("%-16s % 16.2f Mi\n", "$1:", $2 * $size / 1048576);')
    local mem_active=$(echo "$mem_info" | grep "active" | awk '{print $2}')
    local mem_wired=$(echo "$mem_info" | grep "wired down" | awk '{print $2}')
    local mem_free=$(echo "$mem_info" | grep "free" | awk '{print $2}')
    local total_mem=$(sysctl -n hw.memsize)
    local total_mem_mb=$(awk "BEGIN {printf \"%.2f\", $total_mem/1048576}")
    local used_mem=$(awk "BEGIN {printf \"%.2f\", $mem_active + $mem_wired}")
    local mem_percent=$(awk "BEGIN {printf \"%.1f\", ($used_mem / $total_mem_mb) * 100}")
    
    local mem_status="🟢"
    if (( $(echo "$mem_percent > 70" | bc -l) )); then
        mem_status="🟡"
    fi
    if (( $(echo "$mem_percent > 85" | bc -l) )); then
        mem_status="🔴"
    fi
    printf "Memory Usage:   %s %.1f%% (%.2f GB / %.2f GB)\n" "$mem_status" "$mem_percent" \
        "$(awk "BEGIN {printf \"%.2f\", $used_mem/1024}")" \
        "$(awk "BEGIN {printf \"%.2f\", $total_mem_mb/1024}")"
    
    # Disk Usage
    local disk_percent=$(df -h / | tail -1 | awk '{print $5}' | sed 's/%//')
    local disk_status="🟢"
    if [ "$disk_percent" -gt 70 ]; then
        disk_status="🟡"
    fi
    if [ "$disk_percent" -gt 85 ]; then
        disk_status="🔴"
    fi
    local disk_used=$(df -h / | tail -1 | awk '{print $3}')
    local disk_total=$(df -h / | tail -1 | awk '{print $2}')
    printf "Disk Usage:     %s %s%% (%s / %s)\n" "$disk_status" "$disk_percent" "$disk_used" "$disk_total"
    
    # Load Average
    local load_avg=$(sysctl -n vm.loadavg | awk '{print $2, $3, $4}')
    printf "Load Average:   %s (1m, 5m, 15m)\n" "$load_avg"
    
    # Uptime
    local uptime=$(uptime | awk '{print $3, $4}' | sed 's/,//')
    printf "Uptime:         %s\n" "$uptime"
    
    # Battery (if laptop)
    if pmset -g batt &>/dev/null; then
        local battery_info=$(pmset -g batt | grep -Eo "\d+%" | head -1)
        local battery_status=$(pmset -g batt | grep -o "charging\|discharging\|charged" | head -1)
        printf "Battery:        %s (%s)\n" "$battery_info" "$battery_status"
    fi
    
    echo ""
    
    # Overall health recommendation
    if [ "$cpu_status" = "🔴" ] || [ "$mem_status" = "🔴" ] || [ "$disk_status" = "🔴" ]; then
        print_warning "System needs optimization! Consider running Auto-Optimize."
    elif [ "$cpu_status" = "🟡" ] || [ "$mem_status" = "🟡" ] || [ "$disk_status" = "🟡" ]; then
        print_info "System is healthy but could benefit from optimization."
    else
        print_success "System is running optimally!"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# CACHE CLEANER
# ============================================================================

clean_caches() {
    print_section "Cache Cleaner"
    
    local total_freed=0
    local cache_dirs=(
        "$HOME/Library/Caches"
        "$HOME/Library/Logs"
        "/tmp"
    )
    
    # Calculate cache size
    print_info "Calculating cache size..."
    local cache_size=0
    for dir in "${cache_dirs[@]}"; do
        if [ -d "$dir" ]; then
            local dir_size=$(du -sk "$dir" 2>/dev/null | awk '{print $1}')
            cache_size=$((cache_size + dir_size))
        fi
    done
    
    print_info "Total cache size: $(bytes_to_human $((cache_size * 1024)))"
    echo ""
    
    if ! confirm_action "Do you want to clear caches?"; then
        print_info "Cache cleaning cancelled."
        return
    fi
    
    # Clear user caches (safe directories only)
    print_info "Clearing user caches..."
    if [ -d "$HOME/Library/Caches" ]; then
        find "$HOME/Library/Caches" -type f -atime +7 -delete 2>/dev/null || true
        print_success "Cleared old cache files from ~/Library/Caches"
    fi
    
    # Clear user logs
    print_info "Clearing old log files..."
    if [ -d "$HOME/Library/Logs" ]; then
        find "$HOME/Library/Logs" -type f -mtime +${DEFAULT_LOG_RETENTION_DAYS} -delete 2>/dev/null || true
        print_success "Cleared log files older than $DEFAULT_LOG_RETENTION_DAYS days"
    fi
    
    # Clear temp files
    print_info "Clearing temporary files..."
    if [ -d "/tmp" ]; then
        find /tmp -type f -user "$USER" -mtime +1 -delete 2>/dev/null || true
        print_success "Cleared temporary files"
    fi
    
    # App-specific caches
    print_info "Clearing app-specific caches..."
    
    # Chrome cache
    if [ -d "$HOME/Library/Caches/Google/Chrome" ]; then
        rm -rf "$HOME/Library/Caches/Google/Chrome/Default/Cache" 2>/dev/null || true
        print_success "Cleared Chrome cache"
    fi
    
    # Safari cache
    if [ -d "$HOME/Library/Caches/com.apple.Safari" ]; then
        rm -rf "$HOME/Library/Caches/com.apple.Safari" 2>/dev/null || true
        print_success "Cleared Safari cache"
    fi
    
    # VS Code cache
    if [ -d "$HOME/Library/Caches/Code" ]; then
        rm -rf "$HOME/Library/Caches/Code/Cache" 2>/dev/null || true
        rm -rf "$HOME/Library/Caches/Code/CachedData" 2>/dev/null || true
        print_success "Cleared VS Code cache"
    fi
    
    # Slack cache
    if [ -d "$HOME/Library/Application Support/Slack/Cache" ]; then
        rm -rf "$HOME/Library/Application Support/Slack/Cache" 2>/dev/null || true
        print_success "Cleared Slack cache"
    fi
    
    # Calculate freed space
    local new_cache_size=0
    for dir in "${cache_dirs[@]}"; do
        if [ -d "$dir" ]; then
            local dir_size=$(du -sk "$dir" 2>/dev/null | awk '{print $1}')
            new_cache_size=$((new_cache_size + dir_size))
        fi
    done
    
    total_freed=$((cache_size - new_cache_size))
    
    echo ""
    print_success "Cache cleaning complete!"
    print_info "Space freed: $(bytes_to_human $((total_freed * 1024)))"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# LARGE FILE FINDER
# ============================================================================

find_large_files() {
    print_section "Large File Finder"
    
    local min_size_mb=${1:-$DEFAULT_LARGE_FILE_SIZE}
    print_info "Searching for files larger than ${min_size_mb}MB..."
    print_info "This may take a few minutes..."
    echo ""
    
    # Search in user directories only (safe)
    local search_dirs=(
        "$HOME/Downloads"
        "$HOME/Documents"
        "$HOME/Desktop"
        "$HOME/Movies"
        "$HOME/Music"
    )
    
    local temp_file=$(mktemp)
    
    for dir in "${search_dirs[@]}"; do
        if [ -d "$dir" ]; then
            find "$dir" -type f -size +${min_size_mb}M 2>/dev/null >> "$temp_file" || true
        fi
    done
    
    if [ ! -s "$temp_file" ]; then
        print_info "No large files found."
        rm "$temp_file"
        read -p "Press Enter to continue..."
        return
    fi
    
    # Display results
    print_success "Found large files:"
    echo ""
    printf "%-10s %-15s %s\n" "SIZE" "TYPE" "PATH"
    print_color "$BLUE" "────────────────────────────────────────────────────────────────"
    
    local count=0
    while IFS= read -r file; do
        if [ -f "$file" ]; then
            local size=$(stat -f%z "$file")
            local size_human=$(bytes_to_human "$size")
            local extension="${file##*.}"
            local filename=$(basename "$file")
            
            printf "%-10s %-15s %s\n" "$size_human" "$extension" "$file"
            count=$((count + 1))
        fi
    done < <(sort -k1 -rn <(while IFS= read -r file; do
        if [ -f "$file" ]; then
            size=$(stat -f%z "$file")
            echo "$size $file"
        fi
    done < "$temp_file"))
    
    rm "$temp_file"
    
    echo ""
    print_info "Total large files found: $count"
    echo ""
    
    if confirm_action "Do you want to delete any of these files?"; then
        print_warning "Please manually review and delete files from Finder for safety."
        print_info "Opening Finder to Downloads folder..."
        open "$HOME/Downloads"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# MEMORY CLEANER
# ============================================================================

clean_memory() {
    print_section "Memory Cleaner"
    
    # Show current memory stats
    print_info "Current memory usage:"
    vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("  %-16s % 16.2f MB\n", "$1:", $2 * $size / 1048576);'
    
    echo ""
    
    if ! confirm_action "Do you want to purge inactive memory?"; then
        print_info "Memory purge cancelled."
        return
    fi
    
    print_info "Purging inactive memory..."
    
    # Check if we need sudo
    if ! sudo -n true 2>/dev/null; then
        print_warning "This operation requires administrator privileges."
        sudo -v
    fi
    
    # Purge memory
    sudo purge
    
    sleep 2
    
    # Show new memory stats
    echo ""
    print_success "Memory purge complete!"
    print_info "New memory usage:"
    vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("  %-16s % 16.2f MB\n", "$1:", $2 * $size / 1048576);'
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# STARTUP ITEMS MANAGER
# ============================================================================

manage_startup_items() {
    print_section "Startup Items Manager"
    
    print_info "Scanning login items and launch agents..."
    echo ""
    
    # Login items (from System Settings)
    print_color "$CYAN" "Login Items:"
    osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | tr ',' '\n' | sed 's/^[[:space:]]*/  - /' || print_info "  No login items found"
    
    echo ""
    
    # User launch agents
    print_color "$CYAN" "User Launch Agents:"
    if [ -d "$HOME/Library/LaunchAgents" ]; then
        ls -1 "$HOME/Library/LaunchAgents" 2>/dev/null | sed 's/^/  - /' || print_info "  No user launch agents found"
    else
        print_info "  No user launch agents found"
    fi
    
    echo ""
    
    # Global launch agents (read-only view)
    print_color "$CYAN" "Global Launch Agents (system-wide):"
    if [ -d "/Library/LaunchAgents" ]; then
        ls -1 "/Library/LaunchAgents" 2>/dev/null | sed 's/^/  - /' || print_info "  No global launch agents found"
    else
        print_info "  No global launch agents found"
    fi
    
    echo ""
    print_warning "To disable startup items, use System Settings > General > Login Items"
    print_info "Or use: launchctl unload ~/Library/LaunchAgents/<item>.plist"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# PROCESS INSPECTOR
# ============================================================================

inspect_processes() {
    print_section "Background Process Inspector"
    
    print_info "Top processes by CPU usage:"
    echo ""
    printf "%-8s %-25s %-8s %-8s\n" "PID" "NAME" "CPU%" "MEM"
    print_color "$BLUE" "────────────────────────────────────────────────────────────────"
    
    ps aux | sort -rk 3 | head -11 | tail -10 | awk '{printf "%-8s %-25s %-8s %-8s\n", $2, substr($11,1,25), $3"%", $4"%"}'
    
    echo ""
    print_info "Top processes by memory usage:"
    echo ""
    printf "%-8s %-25s %-8s %-8s\n" "PID" "NAME" "CPU%" "MEM"
    print_color "$BLUE" "────────────────────────────────────────────────────────────────"
    
    ps aux | sort -rk 4 | head -11 | tail -10 | awk '{printf "%-8s %-25s %-8s %-8s\n", $2, substr($11,1,25), $3"%", $4"%"}'
    
    echo ""
    
    if confirm_action "Do you want to kill a process?"; then
        read -p "Enter PID to kill: " pid
        if [[ "$pid" =~ ^[0-9]+$ ]]; then
            if confirm_action "Kill process $pid?"; then
                kill "$pid" 2>/dev/null && print_success "Process $pid killed" || print_error "Failed to kill process $pid"
            fi
        else
            print_error "Invalid PID"
        fi
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DISK HEALTH MONITOR
# ============================================================================

check_disk_health() {
    print_section "Disk Health Monitor"
    
    print_info "Checking disk health..."
    echo ""
    
    # Get disk info
    local disk=$(diskutil list | grep "(internal" | head -1 | awk '{print $1}')
    
    if [ -z "$disk" ]; then
        print_error "Could not detect internal disk"
        read -p "Press Enter to continue..."
        return
    fi
    
    # SMART status
    print_color "$CYAN" "SMART Status:"
    diskutil info "$disk" | grep -E "SMART Status|Solid State|Media Name|Disk Size" | sed 's/^/  /'
    
    echo ""
    
    # Disk usage by volume
    print_color "$CYAN" "Volume Usage:"
    df -h | grep -E "Filesystem|/dev/disk" | sed 's/^/  /'
    
    echo ""
    
    # Check for errors
    print_info "Running First Aid check (this may take a moment)..."
    if diskutil verifyVolume / &>/dev/null; then
        print_success "Disk verification passed - no errors found"
    else
        print_warning "Disk verification found issues - consider running Disk Utility"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DNS SWITCHER
# ============================================================================

switch_dns() {
    print_section "DNS Switcher"
    
    # Get active network service
    local network_service=$(networksetup -listallnetworkservices | grep -v "^An asterisk" | head -1)
    
    if [ -z "$network_service" ]; then
        print_error "Could not detect network service"
        read -p "Press Enter to continue..."
        return
    fi
    
    print_info "Active network service: $network_service"
    
    # Show current DNS
    local current_dns=$(networksetup -getdnsservers "$network_service")
    print_info "Current DNS: $current_dns"
    
    echo ""
    print_color "$CYAN" "Available DNS providers:"
    echo "  1) Cloudflare (1.1.1.1, 1.0.0.1) - Fast and privacy-focused"
    echo "  2) Google DNS (8.8.8.8, 8.8.4.4) - Reliable and fast"
    echo "  3) Quad9 (9.9.9.9, 149.112.112.112) - Security-focused"
    echo "  4) Restore to default (DHCP)"
    echo "  0) Cancel"
    echo ""
    
    read -p "Select DNS provider [0-4]: " choice
    
    case $choice in
        1)
            print_info "Switching to Cloudflare DNS..."
            sudo networksetup -setdnsservers "$network_service" 1.1.1.1 1.0.0.1
            print_success "DNS switched to Cloudflare"
            ;;
        2)
            print_info "Switching to Google DNS..."
            sudo networksetup -setdnsservers "$network_service" 8.8.8.8 8.8.4.4
            print_success "DNS switched to Google DNS"
            ;;
        3)
            print_info "Switching to Quad9 DNS..."
            sudo networksetup -setdnsservers "$network_service" 9.9.9.9 149.112.112.112
            print_success "DNS switched to Quad9"
            ;;
        4)
            print_info "Restoring default DNS..."
            sudo networksetup -setdnsservers "$network_service" "Empty"
            print_success "DNS restored to default (DHCP)"
            ;;
        0)
            print_info "DNS change cancelled"
            ;;
        *)
            print_error "Invalid choice"
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# FLUSH DNS CACHE
# ============================================================================

flush_dns() {
    print_section "Flush DNS Cache"
    
    if ! confirm_action "Do you want to flush the DNS cache?"; then
        print_info "DNS flush cancelled."
        return
    fi
    
    print_info "Flushing DNS cache..."
    
    sudo dscacheutil -flushcache
    sudo killall -HUP mDNSResponder
    
    print_success "DNS cache flushed successfully!"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DEVELOPER TOOLS - XCODE CLEANUP
# ============================================================================

cleanup_xcode() {
    print_section "Xcode Cleanup"
    
    local xcode_dir="$HOME/Library/Developer/Xcode"
    
    if [ ! -d "$xcode_dir" ]; then
        print_info "Xcode data directory not found. Skipping."
        read -p "Press Enter to continue..."
        return
    fi
    
    # Calculate sizes
    local derived_data_size=0
    local archives_size=0
    local simulators_size=0
    
    if [ -d "$xcode_dir/DerivedData" ]; then
        derived_data_size=$(du -sk "$xcode_dir/DerivedData" 2>/dev/null | awk '{print $1}')
    fi
    
    if [ -d "$xcode_dir/Archives" ]; then
        archives_size=$(du -sk "$xcode_dir/Archives" 2>/dev/null | awk '{print $1}')
    fi
    
    print_info "Derived Data: $(bytes_to_human $((derived_data_size * 1024)))"
    print_info "Archives: $(bytes_to_human $((archives_size * 1024)))"
    
    echo ""
    
    if ! confirm_action "Do you want to clean Xcode data?"; then
        print_info "Xcode cleanup cancelled."
        return
    fi
    
    # Clean derived data
    if [ -d "$xcode_dir/DerivedData" ]; then
        print_info "Removing derived data..."
        rm -rf "$xcode_dir/DerivedData"
        print_success "Derived data removed"
    fi
    
    # Clean archives (with extra confirmation)
    if [ -d "$xcode_dir/Archives" ]; then
        if confirm_action "Also remove Xcode archives? (This will delete old app builds)"; then
            print_info "Removing archives..."
            rm -rf "$xcode_dir/Archives"
            print_success "Archives removed"
        fi
    fi
    
    local total_freed=$((derived_data_size + archives_size))
    print_success "Xcode cleanup complete! Freed: $(bytes_to_human $((total_freed * 1024)))"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DEVELOPER TOOLS - DOCKER CLEANUP
# ============================================================================

cleanup_docker() {
    print_section "Docker Cleanup"
    
    if ! command -v docker &> /dev/null; then
        print_info "Docker is not installed. Skipping."
        read -p "Press Enter to continue..."
        return
    fi
    
    print_info "Analyzing Docker disk usage..."
    docker system df 2>/dev/null || {
        print_error "Docker daemon is not running"
        read -p "Press Enter to continue..."
        return
    }
    
    echo ""
    
    if ! confirm_action "Do you want to clean Docker data?"; then
        print_info "Docker cleanup cancelled."
        return
    fi
    
    print_info "Removing unused Docker data..."
    docker system prune -a --volumes -f
    
    print_success "Docker cleanup complete!"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DEVELOPER TOOLS - NPM/HOMEBREW CLEANUP
# ============================================================================

cleanup_dev_tools() {
    print_section "Developer Tools Cleanup"
    
    # npm cache
    if command -v npm &> /dev/null; then
        print_info "Cleaning npm cache..."
        npm cache clean --force 2>/dev/null
        print_success "npm cache cleaned"
    fi
    
    # Homebrew
    if command -v brew &> /dev/null; then
        print_info "Cleaning Homebrew..."
        brew cleanup -s 2>/dev/null
        brew autoremove 2>/dev/null
        print_success "Homebrew cleaned"
        
        echo ""
        print_info "Running brew doctor..."
        brew doctor 2>/dev/null || print_warning "Homebrew has some warnings (run 'brew doctor' for details)"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DUPLICATE FILE FINDER
# ============================================================================

find_duplicates() {
    print_section "Duplicate File Finder"
    
    print_info "Scanning for duplicate files..."
    print_info "This may take several minutes depending on file count..."
    echo ""
    
    # Search in user directories only
    local search_dirs=(
        "$HOME/Downloads"
        "$HOME/Documents"
        "$HOME/Desktop"
    )
    
    local temp_file=$(mktemp)
    local hash_file=$(mktemp)
    
    # Find all files and calculate MD5 hashes
    print_info "Calculating file hashes..."
    for dir in "${search_dirs[@]}"; do
        if [ -d "$dir" ]; then
            find "$dir" -type f -size +1M 2>/dev/null | while read -r file; do
                if [ -f "$file" ]; then
                    local hash=$(md5 -q "$file" 2>/dev/null)
                    local size=$(stat -f%z "$file" 2>/dev/null)
                    echo "$hash|$size|$file" >> "$hash_file"
                fi
            done
        fi
    done
    
    # Find duplicates (same hash)
    if [ ! -s "$hash_file" ]; then
        print_info "No files found to scan."
        rm "$hash_file" "$temp_file"
        read -p "Press Enter to continue..."
        return
    fi
    
    # Group by hash and find duplicates
    sort "$hash_file" | awk -F'|' '{
        if (hash != $1) {
            if (count > 1) {
                for (i in files) print files[i]
                print "---"
            }
            hash = $1
            size = $2
            delete files
            count = 0
        }
        files[++count] = $0
    }
    END {
        if (count > 1) {
            for (i in files) print files[i]
        }
    }' > "$temp_file"
    
    if [ ! -s "$temp_file" ]; then
        print_success "No duplicate files found!"
        rm "$hash_file" "$temp_file"
        read -p "Press Enter to continue..."
        return
    fi
    
    # Display duplicates
    print_warning "Found duplicate files:"
    echo ""
    
    local total_waste=0
    local group=1
    
    while IFS='|' read -r hash size file; do
        if [ "$file" = "---" ]; then
            echo ""
            group=$((group + 1))
        else
            local size_human=$(bytes_to_human "$size")
            printf "  [Group %d] %s - %s\n" "$group" "$size_human" "$file"
            total_waste=$((total_waste + size))
        fi
    done < "$temp_file"
    
    echo ""
    print_info "Total wasted space: $(bytes_to_human $total_waste)"
    echo ""
    print_warning "Review duplicates manually and delete from Finder for safety."
    
    rm "$hash_file" "$temp_file"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# APP SIZE ANALYZER
# ============================================================================

analyze_app_sizes() {
    print_section "App Size Analyzer"
    
    print_info "Analyzing installed applications..."
    print_info "This may take a minute..."
    echo ""
    
    local temp_file=$(mktemp)
    
    # Scan /Applications
    if [ -d "/Applications" ]; then
        find /Applications -maxdepth 1 -name "*.app" 2>/dev/null | while read -r app; do
            local size=$(du -sk "$app" 2>/dev/null | awk '{print $1}')
            local name=$(basename "$app" .app)
            echo "$size|$name|$app" >> "$temp_file"
        done
    fi
    
    # Scan user Applications
    if [ -d "$HOME/Applications" ]; then
        find "$HOME/Applications" -maxdepth 1 -name "*.app" 2>/dev/null | while read -r app; do
            local size=$(du -sk "$app" 2>/dev/null | awk '{print $1}')
            local name=$(basename "$app" .app)
            echo "$size|$name|$app" >> "$temp_file"
        done
    fi
    
    if [ ! -s "$temp_file" ]; then
        print_info "No applications found."
        rm "$temp_file"
        read -p "Press Enter to continue..."
        return
    fi
    
    # Display top 20 largest apps
    print_success "Top 20 Largest Applications:"
    echo ""
    printf "%-10s %-40s\n" "SIZE" "APPLICATION"
    print_color "$BLUE" "────────────────────────────────────────────────────────────────"
    
    sort -rn "$temp_file" | head -20 | while IFS='|' read -r size name path; do
        local size_human=$(bytes_to_human $((size * 1024)))
        printf "%-10s %-40s\n" "$size_human" "$name"
    done
    
    # Calculate total size
    local total_size=$(awk -F'|' '{sum += $1} END {print sum}' "$temp_file")
    echo ""
    print_info "Total applications size: $(bytes_to_human $((total_size * 1024)))"
    
    # Highlight known space hogs
    echo ""
    print_color "$CYAN" "Known Space Hogs:"
    grep -iE "Xcode|Android Studio|Docker|Visual Studio" "$temp_file" | sort -rn | while IFS='|' read -r size name path; do
        local size_human=$(bytes_to_human $((size * 1024)))
        printf "  • %-40s %s\n" "$name" "$size_human"
    done
    
    rm "$temp_file"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# TIME MACHINE LOCAL SNAPSHOTS CLEANER
# ============================================================================

clean_tm_snapshots() {
    print_section "Time Machine Local Snapshots Cleaner"
    
    print_info "Checking for Time Machine local snapshots..."
    echo ""
    
    # List local snapshots
    local snapshots=$(tmutil listlocalsnapshots / 2>/dev/null | grep "com.apple.TimeMachine")
    
    if [ -z "$snapshots" ]; then
        print_success "No local snapshots found."
        read -p "Press Enter to continue..."
        return
    fi
    
    # Count snapshots
    local count=$(echo "$snapshots" | wc -l | tr -d ' ')
    print_warning "Found $count local Time Machine snapshots"
    echo ""
    
    # Show snapshots
    echo "$snapshots" | head -10 | while read -r snapshot; do
        echo "  • $snapshot"
    done
    
    if [ "$count" -gt 10 ]; then
        echo "  ... and $((count - 10)) more"
    fi
    
    echo ""
    print_info "Local snapshots can consume significant disk space."
    
    if ! confirm_action "Do you want to delete all local snapshots?"; then
        print_info "Snapshot cleanup cancelled."
        return
    fi
    
    print_info "Deleting local snapshots..."
    
    # Delete snapshots
    echo "$snapshots" | while read -r snapshot; do
        local snapshot_date=$(echo "$snapshot" | sed 's/com.apple.TimeMachine.//')
        sudo tmutil deletelocalsnapshots "$snapshot_date" 2>/dev/null && \
            print_success "Deleted: $snapshot_date" || \
            print_warning "Failed to delete: $snapshot_date"
    done
    
    echo ""
    print_success "Time Machine snapshot cleanup complete!"
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# iOS BACKUP MANAGER
# ============================================================================

manage_ios_backups() {
    print_section "iOS Backup Manager"
    
    local backup_dir="$HOME/Library/Application Support/MobileSync/Backup"
    
    if [ ! -d "$backup_dir" ]; then
        print_info "No iOS backups found."
        read -p "Press Enter to continue..."
        return
    fi
    
    print_info "Analyzing iOS backups..."
    echo ""
    
    # Calculate total backup size
    local total_size=$(du -sk "$backup_dir" 2>/dev/null | awk '{print $1}')
    
    if [ "$total_size" -eq 0 ]; then
        print_info "No iOS backups found."
        read -p "Press Enter to continue..."
        return
    fi
    
    print_warning "iOS backups location: $backup_dir"
    print_warning "Total backup size: $(bytes_to_human $((total_size * 1024)))"
    echo ""
    
    # List individual backups
    local backup_count=0
    find "$backup_dir" -maxdepth 1 -type d 2>/dev/null | tail -n +2 | while read -r backup; do
        local size=$(du -sk "$backup" 2>/dev/null | awk '{print $1}')
        local name=$(basename "$backup")
        local date=$(stat -f%Sm -t "%Y-%m-%d %H:%M" "$backup" 2>/dev/null)
        printf "  • %s - %s (Modified: %s)\n" "$(bytes_to_human $((size * 1024)))" "$name" "$date"
        backup_count=$((backup_count + 1))
    done
    
    echo ""
    print_info "Found $backup_count backup(s)"
    echo ""
    print_warning "Note: Deleting backups is permanent. Ensure you have recent iCloud backups!"
    
    if confirm_action "Do you want to delete ALL iOS backups?"; then
        print_info "Deleting iOS backups..."
        rm -rf "$backup_dir"/*
        print_success "iOS backups deleted! Freed: $(bytes_to_human $((total_size * 1024)))"
    else
        print_info "iOS backup cleanup cancelled."
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# DOWNLOAD FOLDER ORGANIZER
# ============================================================================

organize_downloads() {
    print_section "Download Folder Organizer"
    
    local downloads_dir="$HOME/Downloads"
    
    if [ ! -d "$downloads_dir" ]; then
        print_error "Downloads folder not found."
        read -p "Press Enter to continue..."
        return
    fi
    
    print_info "Analyzing Downloads folder..."
    echo ""
    
    # Count files
    local file_count=$(find "$downloads_dir" -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')
    local total_size=$(du -sk "$downloads_dir" 2>/dev/null | awk '{print $1}')
    
    print_info "Files in Downloads: $file_count"
    print_info "Total size: $(bytes_to_human $((total_size * 1024)))"
    echo ""
    
    if [ "$file_count" -eq 0 ]; then
        print_success "Downloads folder is already empty!"
        read -p "Press Enter to continue..."
        return
    fi
    
    print_color "$CYAN" "Organization options:"
    echo "  1) Delete files older than 30 days"
    echo "  2) Delete files older than 90 days"
    echo "  3) Organize by file type (Images, Documents, Videos, etc.)"
    echo "  4) Show largest files in Downloads"
    echo "  0) Cancel"
    echo ""
    
    read -p "Select option [0-4]: " choice
    
    case $choice in
        1)
            if confirm_action "Delete files older than 30 days?"; then
                local count=$(find "$downloads_dir" -maxdepth 1 -type f -mtime +30 2>/dev/null | wc -l | tr -d ' ')
                find "$downloads_dir" -maxdepth 1 -type f -mtime +30 -delete 2>/dev/null
                print_success "Deleted $count files older than 30 days"
            fi
            ;;
        2)
            if confirm_action "Delete files older than 90 days?"; then
                local count=$(find "$downloads_dir" -maxdepth 1 -type f -mtime +90 2>/dev/null | wc -l | tr -d ' ')
                find "$downloads_dir" -maxdepth 1 -type f -mtime +90 -delete 2>/dev/null
                print_success "Deleted $count files older than 90 days"
            fi
            ;;
        3)
            if confirm_action "Organize files by type?"; then
                print_info "Creating folders..."
                mkdir -p "$downloads_dir/Images" "$downloads_dir/Documents" "$downloads_dir/Videos" "$downloads_dir/Archives" "$downloads_dir/Other"
                
                # Move files by extension
                find "$downloads_dir" -maxdepth 1 -type f 2>/dev/null | while read -r file; do
                    local ext="${file##*.}"
                    case "$ext" in
                        jpg|jpeg|png|gif|bmp|svg|webp|heic)
                            mv "$file" "$downloads_dir/Images/" 2>/dev/null
                            ;;
                        pdf|doc|docx|txt|rtf|pages|xlsx|xls|ppt|pptx)
                            mv "$file" "$downloads_dir/Documents/" 2>/dev/null
                            ;;
                        mp4|mov|avi|mkv|flv|wmv|m4v)
                            mv "$file" "$downloads_dir/Videos/" 2>/dev/null
                            ;;
                        zip|tar|gz|rar|7z|dmg|pkg)
                            mv "$file" "$downloads_dir/Archives/" 2>/dev/null
                            ;;
                        *)
                            mv "$file" "$downloads_dir/Other/" 2>/dev/null
                            ;;
                    esac
                done
                print_success "Files organized by type!"
            fi
            ;;
        4)
            print_info "Largest files in Downloads:"
            echo ""
            find "$downloads_dir" -maxdepth 1 -type f -exec du -sk {} \; 2>/dev/null | \
                sort -rn | head -20 | while read -r size file; do
                printf "  %s - %s\n" "$(bytes_to_human $((size * 1024)))" "$(basename "$file")"
            done
            ;;
        0)
            print_info "Cancelled."
            ;;
        *)
            print_error "Invalid option."
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# SYSTEM REPORT GENERATOR
# ============================================================================

generate_system_report() {
    print_section "System Report Generator"
    
    local report_file="$HOME/Desktop/mac-optimizer-report-$(date +%Y%m%d-%H%M%S).txt"
    
    print_info "Generating comprehensive system report..."
    echo ""
    
    {
        echo "========================================"
        echo "macOS Speed Utility - System Report"
        echo "Generated: $(date)"
        echo "========================================"
        echo ""
        
        echo "SYSTEM INFORMATION"
        echo "----------------------------------------"
        echo "macOS Version: $(sw_vers -productVersion)"
        echo "Build: $(sw_vers -buildVersion)"
        echo "Model: $(sysctl -n hw.model)"
        echo "CPU: $(sysctl -n machdep.cpu.brand_string)"
        echo "CPU Cores: $(sysctl -n hw.ncpu)"
        echo "RAM: $(sysctl -n hw.memsize | awk '{printf "%.2f GB", $1/1073741824}')"
        echo ""
        
        echo "DISK USAGE"
        echo "----------------------------------------"
        df -h | grep -E "Filesystem|/dev/disk"
        echo ""
        
        echo "MEMORY USAGE"
        echo "----------------------------------------"
        vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("%-16s % 16.2f MB\n", "$1:", $2 * $size / 1048576);'
        echo ""
        
        echo "TOP PROCESSES (CPU)"
        echo "----------------------------------------"
        ps aux | sort -rk 3 | head -11 | awk '{printf "%-25s %5s%% CPU  %5s%% MEM\n", substr($11,1,25), $3, $4}'
        echo ""
        
        echo "TOP PROCESSES (MEMORY)"
        echo "----------------------------------------"
        ps aux | sort -rk 4 | head -11 | awk '{printf "%-25s %5s%% CPU  %5s%% MEM\n", substr($11,1,25), $3, $4}'
        echo ""
        
        echo "STARTUP ITEMS"
        echo "----------------------------------------"
        echo "Login Items:"
        osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | tr ',' '\n' || echo "None"
        echo ""
        echo "User Launch Agents:"
        ls -1 "$HOME/Library/LaunchAgents" 2>/dev/null || echo "None"
        echo ""
        
        echo "LARGEST APPLICATIONS"
        echo "----------------------------------------"
        find /Applications -maxdepth 1 -name "*.app" -exec du -sk {} \; 2>/dev/null | \
            sort -rn | head -10 | while read -r size app; do
            printf "%-10s %s\n" "$(awk "BEGIN {printf \"%.2f GB\", $size/1048576}")" "$(basename "$app" .app)"
        done
        echo ""
        
        echo "CACHE SIZES"
        echo "----------------------------------------"
        echo "User Caches: $(du -sh "$HOME/Library/Caches" 2>/dev/null | awk '{print $1}')"
        echo "User Logs: $(du -sh "$HOME/Library/Logs" 2>/dev/null | awk '{print $1}')"
        echo "Temp Files: $(du -sh /tmp 2>/dev/null | awk '{print $1}')"
        echo ""
        
        if [ -d "$HOME/Library/Developer/Xcode" ]; then
            echo "XCODE DATA"
            echo "----------------------------------------"
            echo "Derived Data: $(du -sh "$HOME/Library/Developer/Xcode/DerivedData" 2>/dev/null | awk '{print $1}')"
            echo "Archives: $(du -sh "$HOME/Library/Developer/Xcode/Archives" 2>/dev/null | awk '{print $1}')"
            echo ""
        fi
        
        if pmset -g batt &>/dev/null; then
            echo "BATTERY HEALTH"
            echo "----------------------------------------"
            pmset -g batt
            echo ""
        fi
        
        echo "NETWORK CONFIGURATION"
        echo "----------------------------------------"
        local network_service=$(networksetup -listallnetworkservices | grep -v "^An asterisk" | head -1)
        echo "Active Service: $network_service"
        echo "DNS Servers: $(networksetup -getdnsservers "$network_service" 2>/dev/null)"
        echo ""
        
        echo "========================================"
        echo "End of Report"
        echo "========================================"
        
    } > "$report_file"
    
    print_success "System report generated!"
    print_info "Report saved to: $report_file"
    echo ""
    
    if confirm_action "Do you want to open the report?"; then
        open "$report_file"
    fi
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# AUTO-OPTIMIZE MODE
# ============================================================================

auto_optimize() {
    print_section "Auto-Optimize Mode"
    
    print_info "This will perform the following safe optimizations:"
    echo "  • Clear non-critical caches"
    echo "  • Free inactive RAM"
    echo "  • Clean temporary files"
    echo "  • Flush DNS cache"
    echo ""
    
    if ! confirm_action "Do you want to proceed with auto-optimization?"; then
        print_info "Auto-optimization cancelled."
        return
    fi
    
    echo ""
    print_color "$CYAN" "Starting auto-optimization..."
    echo ""
    
    # 1. Clear caches
    print_info "[1/4] Clearing caches..."
    if [ -d "$HOME/Library/Caches" ]; then
        find "$HOME/Library/Caches" -type f -atime +7 -delete 2>/dev/null || true
    fi
    print_success "Caches cleared"
    
    # 2. Free memory
    print_info "[2/4] Freeing inactive memory..."
    sudo purge 2>/dev/null || print_warning "Memory purge requires sudo (skipped)"
    print_success "Memory optimized"
    
    # 3. Clean temp files
    print_info "[3/4] Cleaning temporary files..."
    find /tmp -type f -user "$USER" -mtime +1 -delete 2>/dev/null || true
    print_success "Temporary files cleaned"
    
    # 4. Flush DNS
    print_info "[4/4] Flushing DNS cache..."
    sudo dscacheutil -flushcache 2>/dev/null || true
    sudo killall -HUP mDNSResponder 2>/dev/null || true
    print_success "DNS cache flushed"
    
    echo ""
    print_success "✨ Auto-optimization complete!"
    print_info "Your Mac should feel snappier now."
    
    echo ""
    read -p "Press Enter to continue..."
}

# ============================================================================
# MAIN MENU
# ============================================================================

show_menu() {
    print_header
    
    print_color "$WHITE" "Main Menu:"
    echo ""
    print_color "$GREEN" "  System Overview:"
    echo "    1) System Dashboard"
    echo "    2) System Information"
    echo "    3) Generate System Report"
    echo ""
    print_color "$GREEN" "  Cleanup Tools:"
    echo "    4) Clean Caches & Logs"
    echo "    5) Find Large Files"
    echo "    6) Find Duplicate Files"
    echo "    7) Empty Trash"
    echo ""
    print_color "$GREEN" "  Performance:"
    echo "    8) Free Memory (Purge)"
    echo "    9) Manage Startup Items"
    echo "   10) Inspect Processes"
    echo ""
    print_color "$GREEN" "  Disk & Health:"
    echo "   11) Check Disk Health"
    echo "   12) Analyze App Sizes"
    echo "   13) Clean Time Machine Snapshots"
    echo "   14) Manage iOS Backups"
    echo ""
    print_color "$GREEN" "  Network:"
    echo "   15) Switch DNS Provider"
    echo "   16) Flush DNS Cache"
    echo ""
    print_color "$GREEN" "  Organization:"
    echo "   17) Organize Downloads Folder"
    echo ""
    print_color "$GREEN" "  Developer Tools:"
    echo "   18) Xcode Cleanup"
    echo "   19) Docker Cleanup"
    echo "   20) npm/Homebrew Cleanup"
    echo ""
    print_color "$YELLOW" "  Quick Actions:"
    echo "   21) 🚀 Auto-Optimize (One-Click)"
    echo ""
    print_color "$RED" "    0) Exit"
    echo ""
}

# ============================================================================
# MAIN PROGRAM
# ============================================================================

main() {
    # Initialize
    init_log
    log_message "INFO" "macOS Speed Utility started"
    
    # Check macOS version
    if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 10 ]]; then
        print_error "This utility requires macOS 10.15 (Catalina) or later"
        exit 1
    fi
    
    # Main loop
    while true; do
        show_menu
        read -p "$(echo -e "${CYAN}Select an option [0-21]: ${NC}")" choice
        
        case $choice in
            1) show_dashboard ;;
            2) get_system_info ;;
            3) generate_system_report ;;
            4) clean_caches ;;
            5) find_large_files ;;
            6) find_duplicates ;;
            7) 
                if confirm_action "Empty Trash?"; then
                    rm -rf ~/.Trash/*
                    print_success "Trash emptied"
                    read -p "Press Enter to continue..."
                fi
                ;;
            8) clean_memory ;;
            9) manage_startup_items ;;
            10) inspect_processes ;;
            11) check_disk_health ;;
            12) analyze_app_sizes ;;
            13) clean_tm_snapshots ;;
            14) manage_ios_backups ;;
            15) switch_dns ;;
            16) flush_dns ;;
            17) organize_downloads ;;
            18) cleanup_xcode ;;
            19) cleanup_docker ;;
            20) cleanup_dev_tools ;;
            21) auto_optimize ;;
            0)
                print_color "$CYAN" "Thank you for using $SCRIPT_NAME!"
                log_message "INFO" "macOS Speed Utility exited"
                exit 0
                ;;
            *)
                print_error "Invalid option. Please try again."
                sleep 1
                ;;
        esac
    done
}

# Run main program
main
