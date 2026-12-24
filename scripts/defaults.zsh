#!/usr/bin/env zsh

# =============================================================================
# macOS User Defaults (UX & Productivity)
# =============================================================================
# Configures macOS preferences for a better user experience.
# Designed to be idempotent (safe to run multiple times).
# Usage: defaults.zsh (also run by: dotfiles macos)
# =============================================================================

set -uo pipefail

# Logging
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
warn() { echo "\033[0;33m⚠️  $*\033[0m" >&2; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap: report and continue
failed=0
TRAPZERR() { failed=1 && error "Error at ${funcfiletrace[1]}"; }

# Close System Settings to prevent it from overriding changes
killall "System Settings" 2>/dev/null || true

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
# Screen Saver
# =============================================================================

# Never start the screen saver, the display turns off instead
defaults -currentHost write com.apple.screensaver idleTime -int 0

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

# Add or remove Dock app
dock_app() {
  local dock=$(defaults read com.apple.dock persistent-apps)
  local url="file://${1// /%20}/"
  local tile="<dict>
    <key>tile-data</key><dict><key>file-data</key><dict>
    <key>_CFURLString</key><string>$url</string>
    <key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>"
  [[ -d $1 ]] || return 0
  if [[ ${2-} == (before|remove) ]]; then
    local apps=(${(f)"$(awk -F'"' '/"_CFURLString" =/ {print $4}' <<<$dock)"})
    local from=${apps[(I)$url]} others=(${apps:#$url})
    local to=${others[(i)*/${${3-}// /%20}.app/]}
    [[ $2 == remove ]] && ((! from)) && return
    [[ $2 == before ]] && { ((to <= ${#others})) &&
      [[ ${apps[to]} != $url ]] || return 0; }
    local plist=$(mktemp)
    defaults export com.apple.dock $plist
    ((from)) && plutil -remove persistent-apps.$((from - 1)) $plist
    [[ $2 == before ]] &&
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

# Dock apps in order
dock_app /System/Applications/Phone.app before Messages
dock_app /System/Applications/FaceTime.app before Mail
dock_app /System/Applications/Books.app before TV
dock_app /System/Applications/Freeform.app before TV
dock_app /System/Applications/Games.app remove
dock_app /Applications/Keynote.app before "App Store"
dock_app /Applications/Numbers.app before "App Store"
dock_app /Applications/Pages.app before "App Store"
dock_app /System/Applications/Home.app
dock_app /System/Applications/Shortcuts.app
dock_app /Applications/Obsidian.app
dock_app /Applications/Xcode.app spacer
dock_app "/Applications/Visual Studio Code.app"

# Set Dock folders in order: path, sort by, display as, view as
dock_folders() {
  local others=$(defaults read com.apple.dock persistent-others 2>/dev/null)
  local urls=() tiles=() dir sort display view
  others=$(awk -F'"' '/"_CFURLString" =/ {print $4}' <<<$others)
  for dir sort display view in "$@"; do
    mkdir -p -- $dir
    urls+=("file://$dir/")
    tiles+=("<dict><key>tile-type</key><string>directory-tile</string>
      <key>tile-data</key><dict><key>file-data</key><dict>
      <key>_CFURLString</key><string>file://$dir/</string>
      <key>_CFURLStringType</key><integer>15</integer></dict>
      <key>arrangement</key><integer>$sort</integer>
      <key>displayas</key><integer>$display</integer>
      <key>showas</key><integer>$view</integer></dict></dict>")
  done
  [[ $others == "${(F)urls}" ]] && return
  defaults write com.apple.dock persistent-others -array $tiles
}

# Dock folders left of the Trash
# Sort 1 name, 3 modified. Display 0 stack, 1 folder. View 0 auto, 2 grid
dock_folders \
  "${HOME}/Projects" 1 0 0 \
  "${HOME}/Downloads" 1 0 0 \
  "${HOME}/Screenshots" 3 1 2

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
  "/Window/Move & Resize/Left & Quarters" '^~3'
  "/Window/Move & Resize/Return to Previous Size" $'^~\u232B'
  "/Window/Fill" $'^~\u21A9'
  "/Window/Center" '^~c'
  "/Window/Full Screen Tile/Left of Screen" $'^~$\uF702'
  "/Window/Full Screen Tile/Right of Screen" $'^~$\uF703'
)
defaults write NSGlobalDomain NSUserKeyEquivalents -dict-add \
  ${shortcuts//\//$'\e'}

# ⌃⌥4 for Arrange > Quarters: its menu path also matches a section title
# JSON keeps the numbers integers, macOS ignores the shortcut otherwise
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add
defaults export com.apple.symbolichotkeys - |
  plutil -replace AppleSymbolicHotKeys.256 -json \
    '{"enabled":true,"value":{"type":"standard","parameters":[52,21,786432]}}' \
    -o - - |
  defaults import com.apple.symbolichotkeys -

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
# Restart affected services
# =============================================================================

killall Finder 2>/dev/null || true
killall Dock 2>/dev/null || true
killall SystemUIServer 2>/dev/null || true

info "Log out for Dark Mode, relaunch apps for window shortcuts."
info "Done. Check for errors above."
exit $failed
