# Mac Performance Utility – Requirements Document

## Overview
A comprehensive, **safe** macOS system optimizer and speed utility implemented as a bash script. Focuses on practical performance improvements without compromising system stability or deleting critical files.

---

## 1. System Cleanup Tools

### 1.1 Cache Cleaner
- **Clear user cache folders**: `~/Library/Caches/*`
- **Clear app-specific caches**: Xcode, Chrome, Safari, VSCode, Slack, etc.
- **Clear system logs**: Logs older than configurable days (default: 30)
- **Safety**: Use whitelisted paths only—never delete system-critical caches
- **Estimate**: Show space to be freed before deletion

### 1.2 Large File Finder
- **Scan disk** for files > configurable size (default: 500 MB)
- **Categorize by type**: Videos (.mp4, .mov, .avi), DMGs, Archives (.zip, .tar.gz), Logs, ISOs
- **Display**: File path, size, last modified date
- **Actions**: Preview path, delete individual files, delete by category

### 1.3 Duplicate File Finder
- **Hash-based detection**: Use MD5/SHA256 for accurate duplicate detection
- **Scan locations**: User home directory, Downloads, Documents
- **Display**: Groups of duplicates with sizes
- **Preview before deletion**: Show all duplicates, allow selection of which to keep
- **Safety**: Never scan/delete from system directories

### 1.4 Old App Uninstaller
- **Identify unused apps**: Not launched in last 30/60/90 days (configurable)
- **Show app details**: Name, size, last used date
- **Remove leftovers**: Safe removal of associated files from:
  - `~/Library/Application Support/`
  - `~/Library/Preferences/`
  - `~/Library/Caches/`
- **Safety**: Whitelist-based removal only, never touch system apps

---

## 2. Performance Optimization Tools

### 2.1 Startup Items Manager
- **Display login items** from multiple sources:
  - System Settings → Login Items
  - `~/Library/LaunchAgents/`
  - `/Library/LaunchAgents/`
  - `/Library/LaunchDaemons/` (read-only view)
- **Toggle startup apps**: Enable/disable launch agents
- **Impact indicator**: Show estimated boot time impact (low/medium/high)

### 2.2 Background Process Inspector
- **Show heavy processes**: Top CPU and RAM consumers
- **Highlight problematic apps**: Apps using >1GB RAM or >50% CPU
- **Process details**: PID, name, CPU%, memory, runtime
- **Actions**: Force quit directly from utility
- **Refresh**: Real-time or manual refresh

### 2.3 Memory Cleaner
- **Trigger memory purge**: Use `sudo purge` to free inactive RAM
- **Auto-free mode**: Automatically purge when RAM usage > threshold (e.g., 85%)
- **Display**: Before/after memory stats (active, inactive, wired, free)
- **Safety**: Uses macOS built-in purge command

### 2.4 Thermal & Fan Control *(optional/advanced)*
- **Monitor CPU temperature**: Read from system sensors
- **Display fan speed**: Current RPM
- **Alerts**: Warn when temperature exceeds safe thresholds
- **Note**: Read-only monitoring (actual fan control requires additional tools)

---

## 3. Disk Performance Tools

### 3.1 SSD Health Monitor
- **Read SMART status**: Use `diskutil` to check SSD health
- **Display metrics**:
  - Total bytes written
  - Power-on hours
  - Temperature
  - Health percentage
- **Estimate lifespan**: Based on write cycles (if available)

### 3.2 Free Disk Space Recommendations
- **Detect space hogs**:
  - Large Trash folder
  - Large cache directories
  - Unused Xcode simulators
  - Old iOS backups (`~/Library/Application Support/MobileSync/`)
  - Time Machine local snapshots
- **Actionable suggestions**: One-click cleanup for each category

### 3.3 App Size Analyzer
- **Show top 20 largest applications**
- **Deep scan**: Calculate actual size including:
  - Application bundle
  - Associated library files
  - Cache files
- **Highlight**: Xcode, Docker, Android Studio (known space hogs)
- **Sort options**: By size, by last used, alphabetically

---

## 4. Network Speed Tools

### 4.1 Internet Speed Test
- **Measure**: Download speed, upload speed, latency/ping
- **Method**: Use `curl` to test against known fast servers
- **Historical results**: Store last 10 tests with timestamps
- **Display**: Current vs. average speeds

### 4.2 DNS Switcher
- **Preset DNS providers**:
  - Cloudflare: `1.1.1.1`, `1.0.0.1`
  - Google DNS: `8.8.8.8`, `8.8.4.4`
  - Quad9: `9.9.9.9`, `149.112.112.112`
  - ISP Default (restore original)
- **Apply system-wide**: Modify network settings via `networksetup`
- **Backup**: Save current DNS before switching
- **Test**: Verify DNS resolution after switch

### 4.3 Flush DNS Cache
- **Execute**: `sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder`
- **Auto-refresh option**: Flush DNS on schedule or after network changes
- **Confirmation**: Display success message

---

## 5. Developer-Friendly Tools *(optional but valuable)*

### 5.1 Xcode Cleanup
- **Remove derived data**: `~/Library/Developer/Xcode/DerivedData/`
- **Remove old simulators**: List and delete unused iOS simulators
- **Clear module cache**: `~/Library/Developer/Xcode/DerivedData/ModuleCache/`
- **Archives cleanup**: Old Xcode archives
- **Estimate**: Show space to be freed (often 10-40 GB)

### 5.2 Docker Cleanup
- **Prune images**: `docker image prune -a`
- **Prune containers**: `docker container prune`
- **Prune volumes**: `docker volume prune`
- **Prune networks**: `docker network prune`
- **System prune**: `docker system prune -a --volumes`
- **Safety**: Confirm before deletion, show space to be freed

### 5.3 Node / Homebrew Cleanup
- **npm cache clean**: `npm cache clean --force`
- **Remove unused brew packages**: `brew autoremove`
- **Brew cleanup**: `brew cleanup -s`
- **Brew doctor**: Run diagnostics and show issues
- **Show space freed**: Display before/after disk usage

---

## 6. System Health Monitoring

### 6.1 Real-time Dashboard
- **CPU load**: Current usage percentage, load average (1/5/15 min)
- **RAM usage**: Active, inactive, wired, free, swap used
- **Disk usage**: Used/free space for all mounted volumes
- **Temperature sensors**: CPU, GPU (if available)
- **Network activity**: Current upload/download rates
- **Refresh rate**: Configurable (1-10 seconds)

### 6.2 Battery Health *(for MacBooks)*
- **Current cycle count**: Number of charge cycles
- **Max capacity**: Current vs. design capacity (percentage)
- **Health status**: Normal, Replace Soon, Replace Now
- **Battery tips**: Recommendations based on health status
- **Charging status**: Currently charging, on battery, fully charged

---

## 7. Smart Auto-Optimize Mode

### One-Click Optimization Routine
A safe, automated optimization that runs the following in sequence:

1. **Clear non-critical caches** (user caches only)
2. **Free inactive RAM** (memory purge)
3. **Close idle background apps** (apps using resources but inactive)
4. **Flush DNS cache**
5. **Clean temp folders** (`/tmp`, `~/Library/Logs/`)
6. **Empty Trash** (optional, with confirmation)
7. **Generate optimization report**: Show what was cleaned and space freed

### Safety Features
- **Dry-run mode**: Preview what will be done without executing
- **Confirmation dialog**: Before any deletion
- **Undo/restore**: Log all actions for potential restoration
- **No sudo required**: Core optimizations work without root access

---

## 8. UX/UI Requirements

### 8.1 Clean Dashboard Interface
- **System overview**: At-a-glance health indicators
- **One-click optimize**: Prominent button for auto-optimize
- **Status indicators**: 
  - 🟢 Green: System healthy
  - 🟡 Yellow: Optimization recommended
  - 🔴 Red: Action required
- **Navigation**: Clear menu structure for all features

### 8.2 Terminal UI Design
- **Color-coded output**: 
  - Green for success
  - Yellow for warnings
  - Red for errors
  - Blue for information
- **Progress indicators**: For long-running operations
- **Interactive menus**: Number-based selection for easy navigation
- **Clear formatting**: Tables for data display, proper spacing

### 8.3 Dark Mode Support *(optional)*
- **Automatic theme detection**: Match system appearance
- **Color adjustments**: Ensure readability in both modes

### 8.4 Safety First
- **Confirmation dialogs**: Before any destructive operation
- **Dry-run preview**: Show what will be affected
- **Action logging**: Record all operations to log file
- **Restore capability**: Backup critical data before deletion
- **Whitelist approach**: Only touch known-safe locations
- **Never require sudo**: Unless absolutely necessary (and warn user)

---

## 9. Technical Requirements

### 9.1 Compatibility
- **macOS versions**: 10.15 (Catalina) and later
- **Architecture**: Intel and Apple Silicon (M1/M2/M3)
- **Shell**: Bash 3.2+ (default macOS bash) or zsh

### 9.2 Dependencies
- **Built-in tools only**: Use native macOS commands where possible
  - `diskutil`, `tmutil`, `networksetup`, `launchctl`
  - `du`, `find`, `df`, `top`, `ps`
  - `mdls` (for file metadata)
- **Optional dependencies**: Detect and use if available
  - `brew` (for Homebrew features)
  - `docker` (for Docker cleanup)
  - `npm` (for Node cleanup)

### 9.3 Performance
- **Fast scans**: Optimize file system operations
- **Background operations**: Long scans don't block UI
- **Caching**: Cache results for quick re-display
- **Minimal resource usage**: The utility itself should be lightweight

### 9.4 Logging & Error Handling
- **Log file**: `~/Library/Logs/mac-speed-utility.log`
- **Error handling**: Graceful failures with helpful messages
- **Verbose mode**: Optional detailed output for debugging
- **Exit codes**: Proper exit codes for scripting integration

---

## 10. Security & Safety Principles

### Core Safety Rules
1. **Never delete system files**: Only touch user-space files
2. **Whitelist approach**: Explicitly define safe paths
3. **Confirm destructive actions**: Always ask before deletion
4. **Backup before delete**: For critical operations
5. **Read-only by default**: Require explicit permission for writes
6. **Minimal privileges**: Avoid `sudo` unless absolutely necessary
7. **Transparent operations**: Log and display all actions
8. **Reversible when possible**: Provide undo/restore mechanisms

### Blacklisted Paths (Never Touch)
- `/System/`
- `/Library/` (except specific safe subdirectories)
- `/usr/` (except `/usr/local/` for Homebrew)
- `/bin/`, `/sbin/`
- `/private/var/db/`
- Any `.app` bundles in `/Applications/` (except for uninstall feature)

### Whitelisted Paths (Safe to Clean)
- `~/Library/Caches/` (user caches)
- `~/Library/Logs/` (user logs)
- `~/.Trash/` (user trash)
- `/tmp/` (temporary files)
- `~/Downloads/` (with user confirmation)
- `~/Library/Developer/Xcode/DerivedData/` (Xcode)

---

## 11. Future Enhancements *(v2.0+)*

- **Scheduled optimization**: Cron-based automatic cleanup
- **Email reports**: Send optimization summaries
- **Cloud backup integration**: Before major cleanups
- **Plugin system**: Allow custom cleanup modules
- **GUI version**: Native macOS app with SwiftUI
- **Network monitoring**: Track bandwidth by application
- **Startup time benchmarking**: Measure and optimize boot time
- **Power usage analysis**: Identify battery-draining apps

---

## Success Metrics

A successful utility should:
- ✅ Free 5-20 GB of disk space on average
- ✅ Reduce startup time by 10-30%
- ✅ Improve system responsiveness (reduce RAM pressure)
- ✅ Complete full optimization in < 2 minutes
- ✅ Run safely without any system damage
- ✅ Be usable by non-technical users
- ✅ Provide clear, actionable insights

---

## Implementation Priority

### Phase 1 (MVP - Core Features)
1. System dashboard
2. Cache cleaner
3. Memory cleaner
4. Large file finder
5. Auto-optimize mode

### Phase 2 (Performance Tools)
6. Startup items manager
7. Background process inspector
8. Disk health monitor
9. App size analyzer

### Phase 3 (Advanced Features)
10. Duplicate file finder
11. DNS switcher
12. Developer tools (Xcode, Docker, npm)
13. Battery health monitor

### Phase 4 (Polish)
14. Enhanced UI/UX
15. Logging and restore features
16. Speed test integration
17. Comprehensive documentation

---

*This requirements document serves as the foundation for building a safe, effective macOS performance utility that delivers real value without compromising system integrity.*
