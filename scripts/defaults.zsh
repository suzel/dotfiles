#!/usr/bin/env zsh

# =============================================================================
# macOS User Defaults (UX & Productivity)
# =============================================================================
# Configures macOS preferences for a better user experience.
# Designed to be idempotent (safe to run multiple times).
# Usage: defaults.zsh (also run by: dotfiles macos)
# =============================================================================

set -uo pipefail

failed=0

# Log Functions
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
warn() { echo "\033[0;33m⚠️  $*\033[0m" >&2; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap: report and continue
TRAPZERR() { error "Error at ${funcfiletrace[1]}" && failed=1; }

# Quits Terminal
quit_terminal() {
  osascript -e 'tell application "Terminal" to quit' 2>/dev/null || return 1
  for _ in {1..50}; do pgrep -xq Terminal && sleep 0.2 || return 0; done
  return 1
}

# Sets a Pro profile key
pro() { plutil -replace "Window Settings.Pro.$1" -$2 $3 "$tp"; }

# Adds an app to the Dock once, spacer first if $2 is spacer.
# With "before <name>", puts it right before that app, moving it if needed.
dock_app() {
  local dock=$(defaults read com.apple.dock persistent-apps)
  local url="file://${1// /%20}/"
  local tile="<dict>
    <key>tile-data</key><dict><key>file-data</key><dict>
    <key>_CFURLString</key><string>$url</string>
    <key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>"
  [[ -d $1 ]] || return 0
  if [[ ${2-} == before ]]; then
    local apps=(${(f)"$(awk -F'"' '/"_CFURLString" =/ {print $4}' <<<$dock)"})
    local from=${apps[(I)$url]} others=(${apps:#$url})
    local to=${others[(i)*/$3.app/]}
    ((to <= ${#others})) && [[ ${apps[to]} != $url ]] || return 0
    local plist=$(mktemp)
    defaults export com.apple.dock $plist
    ((from)) && plutil -remove persistent-apps.$((from - 1)) $plist
    plutil -insert persistent-apps.$((to - 1)) -xml "$tile" $plist
    defaults import com.apple.dock $plist && rm -f -- $plist
    return
  fi
  [[ $dock == *"$1"* || $dock == *"${1// /%20}"* ]] && return
  [[ ${2-} == spacer ]] && defaults write com.apple.dock persistent-apps \
    -array-add '<dict><key>tile-type</key>
    <string>small-spacer-tile</string></dict>'
  defaults write com.apple.dock persistent-apps -array-add "$tile"
}

# Close System Settings to prevent it from overriding changes
osascript -e 'tell application "System Settings" to quit' 2>/dev/null

# =============================================================================
# Finder
# =============================================================================

# Hide path bar at the bottom of Finder windows
defaults write com.apple.finder ShowPathbar -bool false

# Hide status bar at the bottom of Finder windows
defaults write com.apple.finder ShowStatusBar -bool false

# Don't show hidden files
defaults write com.apple.finder AppleShowAllFiles -bool false

# Show file extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# New Finder windows open home directory
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"

# Search the current folder by default
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

# Disable warning when changing file extension
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false

# Disable warning when emptying the Trash
defaults write com.apple.finder WarnOnEmptyTrash -bool false

# Use list view by default
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"

# Keep folders on top when sorting by name
defaults write com.apple.finder _FXSortFoldersFirst -bool true

# =============================================================================
# Trackpad
# =============================================================================

# Enable tap to click for the current user
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad \
  Clicking -bool true
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain \
  com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Tracking speed (0.0 to 3.0, default: 1.0)
defaults write NSGlobalDomain com.apple.trackpad.scaling -float 0.875

# Enable three-finger drag
defaults write com.apple.AppleMultitouchTrackpad \
  TrackpadThreeFingerDrag -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad \
  TrackpadThreeFingerDrag -bool true

# =============================================================================
# Mouse
# =============================================================================

# Natural scroll direction
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool true

# Tracking speed (0.0 to 3.0, default: 1.0)
defaults write NSGlobalDomain com.apple.mouse.scaling -float 0.875

# Enable smart zoom (double-tap with one finger)
defaults write com.apple.driver.AppleBluetoothMultitouch.mouse \
  MouseOneFingerDoubleTapGesture -int 1
defaults write com.apple.AppleMultitouchMouse \
  MouseOneFingerDoubleTapGesture -int 1

# Swipe between pages with one finger (scroll left or right)
defaults write NSGlobalDomain \
  AppleEnableMouseSwipeNavigateWithScrolls -bool true

# Mission Control (double-tap with two fingers)
defaults write com.apple.driver.AppleBluetoothMultitouch.mouse \
  MouseTwoFingerDoubleTapGesture -int 1
defaults write com.apple.AppleMultitouchMouse \
  MouseTwoFingerDoubleTapGesture -int 1

# Swipe between full-screen apps (swipe left or right with two fingers)
defaults write com.apple.driver.AppleBluetoothMultitouch.mouse \
  MouseTwoFingerHorizSwipeGesture -int 2
defaults write com.apple.AppleMultitouchMouse \
  MouseTwoFingerHorizSwipeGesture -int 2

# =============================================================================
# Mission Control
# =============================================================================

# Don't automatically rearrange Spaces based on most recent use
defaults write com.apple.dock mru-spaces -bool false

# Don't group windows by application in Mission Control
defaults write com.apple.dock expose-group-apps -bool false

# Drag windows from anywhere with ctrl+cmd (for apps without a title bar)
defaults write NSGlobalDomain NSWindowShouldDragOnGesture -bool true

# =============================================================================
# Appearance
# =============================================================================

# Enable Dark Mode
defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

# Auto-hide menu bar
defaults write NSGlobalDomain _HIHideMenuBar -bool true

# =============================================================================
# Dock
# =============================================================================

# Auto-hide the Dock
defaults write com.apple.dock autohide -bool true

# Speed up dock show/hide animation
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide-time-modifier -float 0.4

# Set dock icon size
defaults write com.apple.dock tilesize -int 56

# Minimize windows into application icon
defaults write com.apple.dock minimize-to-application -bool true

# Minimize windows using genie effect
defaults write com.apple.dock mineffect -string "genie"

# Don't show recent applications in Dock
defaults write com.apple.dock show-recents -bool false

# Enable spring-loading for all Dock items
defaults write com.apple.dock enable-spring-load-actions-on-all-items -bool true

# Show indicator lights for open applications
defaults write com.apple.dock show-process-indicators -bool true

# Disable launch animation
defaults write com.apple.dock launchanim -bool false

# Make hidden app icons translucent
defaults write com.apple.dock showhidden -bool true

# Disable bottom-right hot corner (Quick Note by default)
defaults write com.apple.dock wvous-br-corner -int 1
defaults write com.apple.dock wvous-br-modifier -int 0

# Phone before FaceTime (macOS puts it after), then apps after macOS's own,
# with a small gap before Xcode
dock_app /System/Applications/Phone.app before FaceTime
dock_app /Applications/Obsidian.app
dock_app /Applications/Xcode.app spacer
dock_app "/Applications/Visual Studio Code.app"
dock_app /Applications/Firefox.app

# =============================================================================
# Keyboard
# =============================================================================

# Disable press-and-hold for keys (enable key repeat)
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Fastest key repeat rate
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Disable auto-correct
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false

# Disable auto-capitalization
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false

# Disable smart quotes and dashes
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# Disable period substitution (double space → period)
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false

# =============================================================================
# Window Tiling
# =============================================================================

# Drag to screen edges or menu bar to tile, or hold ⌥ while dragging
defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool true
defaults write com.apple.WindowManager EnableTopTilingByEdgeDrag -bool true
defaults write com.apple.WindowManager EnableTilingOptionAccelerator -bool true

# No margins between tiled windows
defaults write com.apple.WindowManager EnableTiledWindowMargins -bool false

# Rectangle-style ⌃⌥ shortcuts for Window > Move & Resize, Full Screen Tile
# Menu paths use / here, macOS needs ESC instead
shortcuts=(
  "/Window/Move & Resize/Left" $'^~\uF702'
  "/Window/Move & Resize/Right" $'^~\uF703'
  "/Window/Move & Resize/Top" $'^~\uF700'
  "/Window/Move & Resize/Bottom" $'^~\uF701'
  "/Window/Move & Resize/Top Left" '^~u'
  "/Window/Move & Resize/Top Right" '^~i'
  "/Window/Move & Resize/Bottom Left" '^~j'
  "/Window/Move & Resize/Bottom Right" '^~k'
  "/Window/Move & Resize/Left & Right" '^~2'
  "/Window/Move & Resize/Return to Previous Size" $'^~\u232B'
  "/Window/Fill" $'^~\u21A9'
  "/Window/Center" '^~c'
  "/Window/Full Screen Tile/Left of Screen" $'^~$\uF702'
  "/Window/Full Screen Tile/Right of Screen" $'^~$\uF703'
)
defaults write NSGlobalDomain NSUserKeyEquivalents -dict-add \
  ${shortcuts//\//$'\e'}

# =============================================================================
# Screenshots
# =============================================================================

# Save screenshots to ~/Screenshots
mkdir -p "${HOME}/Screenshots"
defaults write com.apple.screencapture location -string "${HOME}/Screenshots"

# Save screenshots in PNG format
defaults write com.apple.screencapture type -string "png"

# Disable shadow in screenshots
defaults write com.apple.screencapture disable-shadow -bool true

# =============================================================================
# Activity Monitor
# =============================================================================

# Show all processes by default
defaults write com.apple.ActivityMonitor ShowCategory -int 100

# Sort by CPU usage
defaults write com.apple.ActivityMonitor SortColumn -string "CPUUsage"
defaults write com.apple.ActivityMonitor SortDirection -int 0

# =============================================================================
# Animations
# =============================================================================

# Speed up window resize animation
defaults write NSGlobalDomain NSWindowResizeTime -float 0.1

# =============================================================================
# Terminal.app
# =============================================================================

# Use UTF-8 encoding by default
defaults write com.apple.terminal StringEncodings -array 4

# Don't restore windows when re-opening Terminal
defaults write com.apple.terminal NSQuitAlwaysKeepsWindows -bool false

# Focus follows mouse
defaults write com.apple.terminal FocusFollowsMouse -bool true

# Hide line marks
defaults write com.apple.terminal ShowLineMarks -bool false

# Use Pro theme as default
defaults write com.apple.terminal "Default Window Settings" -string "Pro"
defaults write com.apple.terminal "Startup Window Settings" -string "Pro"

# Open new tabs in the same working directory
defaults write com.apple.terminal NewTabWorkingDirectoryBehavior -int 1

# Set font and font size for Pro profile (also creates it on a fresh install).
# Skipped in the test VM: over SSH the Automation prompt waits until timeout.
[[ ${VM-} == true ]] || osascript -e '
tell application "Terminal"
    set font name of settings set "Pro" to "JetBrainsMono Nerd Font"
    set font size of settings set "Pro" to 16
end tell'

# Profile settings live under "Window Settings" → Pro, not at the top level.
# Terminal must be closed, or it writes its in-memory profile back over them.
if [[ ${TERM_PROGRAM-} == Apple_Terminal ]]; then
  warn "Inside Terminal.app: Pro profile skipped, rerun from another terminal."
elif ! quit_terminal; then
  warn "Terminal did not quit: Pro profile skipped, close it and rerun."
elif tp=$(mktemp) && ! defaults export com.apple.Terminal "$tp"; then
  error "Terminal prefs export failed: Pro profile skipped."
  rm -f -- "$tp"
  failed=1
else

  # Scroll-back buffer size
  pro ShouldLimitScrollback bool true
  pro ScrollbackLines integer 100000

  # Disable audible bell, use visual bell instead
  pro Bell bool false
  pro VisualBell bool true
  pro VisualBellOnlyWhenMuted bool false

  # Close window when the shell exits cleanly
  pro shellExitAction integer 1

  # Don't render bold text as bright colors
  pro UseBrightBold bool false

  # Show active process and working directory in window title
  pro ShowActiveProcessInTitle bool true
  pro ShowRepresentedURLInTitle bool true

  defaults import com.apple.Terminal "$tp" || warn "Pro profile import failed."
  rm -f -- "$tp"
fi

# =============================================================================
# Restart affected services
# =============================================================================

killall Finder 2>/dev/null || true
killall Dock 2>/dev/null || true
killall SystemUIServer 2>/dev/null || true

info "Log out for Dark Mode, relaunch apps for window shortcuts."
((failed)) && warn "Some macOS defaults failed, see errors above." ||
  success "macOS user defaults applied successfully."
