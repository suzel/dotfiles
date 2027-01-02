#!/usr/bin/env zsh

# =============================================================================
# Wallpapers
# =============================================================================
# Downloads the Raycast wallpapers to ~/Pictures/Raycast, and the abstract
# macOS ones since Big Sur, from 512 Pixels, to ~/Pictures/macOS.
# Then adds both folders to the Wallpaper settings, in the format of macOS 27,
# which needs Full Disk Access for the terminal.
# Designed to be idempotent: a rerun gets only new and failed wallpapers.
# Usage: wallpapers.zsh (not run by setup.zsh)
# =============================================================================

set -euo pipefail

# Constants
readonly DEST="$HOME/Pictures"
readonly RAYCAST=https://www.raycast.com/wallpapers
readonly RAYCAST_FILES=https://misc-assets.raycast.com/wallpapers
readonly MACOS=https://512pixels.net/projects/default-mac-wallpapers-in-5k/
readonly MACOS_FILES=https://media.512pixels.net/downloads/macos-wallpapers-6k
readonly PHOTOS='Beach|Bridge|Sunrise|Horizon|Big-Sur-Day|Big-Sur-Night'
readonly EXTENSION=com.apple.wallpaper.extension.image
readonly DATA="$HOME/Library/Containers/$EXTENSION/Data/Library"
readonly PREFS="$DATA/Preferences/$EXTENSION"
readonly KEY='ChoiceRequests\.ImageFolders'

# Logging
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap: report and stop
TRAPZERR() { error "Error at ${funcfiletrace[1]}"; }

# Print the images under the address $2 that the page $1 links to
images() {
  curl -fsSL --retry 3 "$1" |
    grep -oE "$2/[A-Za-z0-9_-]+\.(heic|jpg|png)" | sort -u || true
}

# Print the value at the key path $2 of the plist $1
value() { plutil -extract "$2" raw -o - -- "$1"; }

# Print the base64 bookmark of the folder $1, which only Foundation can create.
# Option 1 << 29 is WithoutImplicitSecurityScope, as macOS itself does.
bookmark() {
  osascript -l JavaScript - "$1" <<'EOF'
function run([path]) {
  const url = $.NSURL.fileURLWithPathIsDirectory(path, true)
  return url
    .bookmarkDataWithOptionsIncludingResourceValuesForKeysRelativeToURLError(
      1 << 29, $(), $(), $()
    ).base64EncodedStringWithOptions(0).js
}
EOF
}

# Add the folder $1 to the Wallpaper settings
add_folder() {
  local data entry
  data=$(bookmark "$1")
  entry=$(
    plutil -convert binary1 -o - - <<EOF | xxd -p | tr -d '\n'
<plist version="1.0"><dict>
<key>id</key><string>$(uuidgen)</string>
<key>dateAdded</key><date>$(date -u +%FT%TZ)</date>
<key>originalURL</key><dict>
<key>relative</key><string>file://$1/</string></dict>
<key>originalURLBookmarkData</key><data>$data</data>
<key>cloneURL</key><dict>
<key>relative</key><string>file://$DATA/Caches/$(uuidgen)/</string></dict>
</dict></plist>
EOF
  )
  defaults write "$PREFS" ${KEY//\\/} -array-add -data $entry
}

info "Reading the wallpaper lists..."

# Raycast: the page also lists a preview of each wallpaper
raycast=(${(f)"$(images $RAYCAST $RAYCAST_FILES)"})
raycast=(${raycast:#*preview.png})

# macOS: file names start with the version, take 11 and up without photos
macos=(${(f)"$(images $MACOS $MACOS_FILES)"})
macos=(${(M)macos:#*/(1[1-9]|[2-9][0-9])-*})
macos=(${macos:#*(${~PHOTOS})*})

# Go on with the other site if one is down or has changed
failed=0
(($#raycast)) || { error "No wallpapers found on $RAYCAST" && failed=1; }
(($#macos)) || { error "No wallpapers found on $MACOS" && failed=1; }

# Skip the wallpapers that are already there
mkdir -p "$DEST"/{Raycast,macOS}
missing=()
args=()
for url in $raycast $macos; do
  file="$DEST/macOS/${url:t}"
  [[ $url == $RAYCAST_FILES/* ]] && file="$DEST/Raycast/${url:t}"
  [[ -e $file ]] && continue
  rm -f "$file.part"
  missing+=("$file")
  args+=(-o "$file.part" "$url")
done

# Go on after a failed download, but stop if curl was killed (128 and up)
info "Downloading $#missing wallpapers..."
((! $#missing)) ||
  curl -fLZ --parallel-max 8 --retry 3 --remove-on-error $args ||
  (($? < 128))

# Only complete downloads get their final name
for file in $missing; do
  [[ -e $file.part ]] && mv "$file.part" "$file" && continue
  error "Failed to download ${file:t}"
  failed=1
done

# Read the folders in the Wallpaper settings, stop if the format is unknown
count=$(value "$PREFS.plist" $KEY) || {
  error "Can't read the Wallpaper settings, allow Full Disk Access"
  exit 1
}
folders=()
for ((i = 0; i < count; i++)); do
  folder=$(value "$PREFS.plist" "$KEY.$i" | base64 -d |
    value - originalURL.relative)
  folders+=("$folder")
done

# Add the missing ones, the restarted agent reads them
for dir in "$DEST"/{Raycast,macOS}; do
  (($folders[(Ie)file://$dir/])) && continue
  info "Adding $dir to the Wallpaper settings..."
  add_folder "$dir"
  killall WallpaperAgent || true
done

((failed)) && exit 1
success "$#missing new wallpapers are in $DEST/Raycast and $DEST/macOS"
