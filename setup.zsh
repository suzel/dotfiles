#!/usr/bin/env zsh

# =============================================================================
# Dotfiles Setup
# =============================================================================
# Homebrew, packages, configs and macOS defaults.
# Usage: curl -fsSL https://git.io/suzel-dotfiles | zsh -s (full install)
#        ./setup.zsh config packages (single steps)
# Steps: homebrew repo packages config shell github macos
# =============================================================================

set -euo pipefail

# Logging
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
warn() { echo "\033[0;33m⚠️  $*\033[0m" >&2; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap
TRAPZERR() { error "Error at ${funcfiletrace[1]}" && exit 1; }

readonly DOTFILES="$HOME/Projects/dotfiles"
readonly REPO_URL="https://github.com/suzel/dotfiles.git"
readonly GH_RAW="https://raw.githubusercontent.com"
readonly BREW_URL="$GH_RAW/Homebrew/install/HEAD/install.sh"
readonly CODE_USER="$HOME/Library/Application Support/Code/User"
readonly FIREFOX="$HOME/Library/Application Support/Firefox/Profiles"
readonly FF_APP=/Applications/Firefox.app
readonly FF_POLICIES=/Library/Preferences/org.mozilla.firefox
readonly PRIVACY=x-apple.systempreferences:com.apple.preference.security

links=(
  # Zsh
  config/zsh/.zshenv ~/.zshenv
  config/zsh/.zshenv ~/.config/zsh/.zshenv
  config/zsh/.zshrc ~/.config/zsh/.zshrc
  config/zsh/aliases.zsh ~/.config/zsh/aliases.zsh
  config/zsh/functions ~/.config/zsh/functions

  # Git
  config/git ~/.config/git

  # Terminal
  config/starship/starship.toml ~/.config/starship.toml
  config/rex/init.lua ~/.config/rex/init.lua

  # Claude Code
  config/claude/CLAUDE.md ~/.claude/CLAUDE.md
  config/claude/settings.json ~/.claude/settings.json
  config/claude/guides ~/.claude/guides
  config/claude/skills ~/.claude/skills
  config/claude/agents ~/.claude/agents

  # VS Code
  config/vscode/argv.json ~/.vscode/argv.json
  config/vscode/settings.json $CODE_USER/settings.json
  config/vscode/keybindings.json $CODE_USER/keybindings.json
  config/vscode/tasks.json $CODE_USER/tasks.json

  # Zed
  config/zed/settings.json ~/.config/zed/settings.json
  config/zed/keymap.json ~/.config/zed/keymap.json
  config/zed/tasks.json ~/.config/zed/tasks.json
)

# Homebrew + CLT
homebrew() {
  info "Setting up Homebrew..."
  if [[ ! -x /opt/homebrew/bin/brew ]]; then
    sudo -v
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL "$BREW_URL")"
  fi
  eval "$(/opt/homebrew/bin/brew shellenv)"
  brew analytics off
}

# Clone, no pull
repo() {
  [[ -d $DOTFILES/.git ]] && return
  info "Cloning dotfiles into $DOTFILES..."
  git clone -q "$REPO_URL" "$DOTFILES"
}

# Opens Firefox once in the background, so a new install gets its profile
firefox_profile() {
  [[ ! -d $FIREFOX ]] || ls $FIREFOX &>/dev/null || {
    error "macOS blocks Firefox's data: give this terminal Full Disk Access"
    open "$PRIVACY?Privacy_AllFiles"
    exit 1
  }
  local profiles=($FIREFOX/*.default-release(N/))
  ((${#profiles} == 0)) && [[ -d $FF_APP ]] || return 0
  info "Creating Firefox profile..."
  $FF_APP/Contents/MacOS/firefox --headless &>/dev/null &
  for _ in {1..30}; do
    profiles=($FIREFOX/*.default-release(N/))
    ((${#profiles})) && break
    sleep 1
  done
  sleep 2
  pkill -x firefox || true
}

# Symlink configs, copy userContent.css
config() {
  info "Linking config files and scripts..."
  firefox_profile
  local i src dst f ff=($FIREFOX/*.default-release(N/))
  ((${#ff})) && links+=(
    config/firefox/user.js $ff[1]/user.js
    config/firefox/customKeys.json $ff[1]/customKeys.json
    config/firefox/chrome/userChrome.css $ff[1]/chrome/userChrome.css
  )
  ((${#ff})) && [[ -L $ff[1]/chrome ]] && rm $ff[1]/chrome
  plutil -extract policies xml1 -o - $DOTFILES/config/firefox/policies.json |
    sudo defaults import $FF_POLICIES -
  sudo defaults write $FF_POLICIES EnterprisePoliciesEnabled -bool true
  for ((i = 1; i < ${#links}; i += 2)); do
    src=${links[i]} dst=${links[i + 1]}
    mkdir -p "${dst:h}"
    [[ -e $dst && ! -L $dst ]] && rm -rf "$dst"
    ln -sfn "$DOTFILES/$src" "$dst"
  done
  ((${#ff})) &&
    cp $DOTFILES/config/firefox/chrome/userContent.css $ff[1]/chrome/
  mkdir -p ~/Scripts
  ln -sf $DOTFILES/scripts/*.zsh ~/Scripts/
  rm -f ~/Scripts/*(N-@) ~/.claude/*(N-@)
}

# Brewfile install
packages() {
  info "Installing Brewfile packages (quiet, may take a while)..."
  local brewfile="$DOTFILES/config/brew/Brewfile"
  [[ $(mdutil -s /) == *"Indexing enabled"* ]] ||
    export HOMEBREW_BUNDLE_MAS_SKIP="$(awk '/^mas / {print $NF}' "$brewfile")"
  local -x HOMEBREW_NO_AUTO_UPDATE=1
  brew bundle -q --file="$brewfile" ||
    warn "Some packages failed, re-run: dotfiles packages"
  brew cleanup --prune=all >/dev/null
  brew autoupdate delete >/dev/null
  mkdir -p ~/Library/LaunchAgents
  brew autoupdate start 03:00 --upgrade --cleanup --ac-only \
    --notify-on-error &>/dev/null
}

# Homebrew zsh as login shell
shell() {
  info "Setting Homebrew zsh as login shell..."
  local zsh=/opt/homebrew/bin/zsh
  [[ -x $zsh ]] || {
    warn "Homebrew zsh not found, skipping"
    return
  }
  grep -qx $zsh /etc/shells ||
    print -r -- $zsh | sudo tee -a /etc/shells >/dev/null
  [[ $(dscl . -read ~ UserShell) == *$zsh ]] || sudo chsh -s $zsh $USER
}

# GitHub login, signing key, Keychain
github() {
  info "Setting up GitHub (approve in the browser)..."
  local scope=admin:ssh_signing_key
  gh auth status &>/dev/null ||
    gh auth login -h github.com -p ssh -w -s $scope </dev/tty
  [[ $(gh auth status 2>&1) == *$scope* ]] ||
    gh auth refresh -h github.com -s $scope </dev/tty
  gh ssh-key add ~/.ssh/id_ed25519.pub --type signing \
    --title "$(scutil --get ComputerName)"
  chmod 700 ~/.ssh
  grep -qx '  UseKeychain yes' ~/.ssh/config 2>/dev/null ||
    print -r -- $'\nHost *\n  UseKeychain yes\n  AddKeysToAgent yes' \
      >>~/.ssh/config
  ssh-add --apple-use-keychain ~/.ssh/id_ed25519 </dev/tty
}

# macOS defaults, then Rex settings. Rex is unquarantined, or its first open
# waits for a Gatekeeper prompt.
macos() {
  info "Applying macOS settings..."
  zsh "$DOTFILES/scripts/defaults.zsh"
  xattr -drs com.apple.quarantine /Applications/Rex.app
  open -ga Rex && sleep 5
  rex -C "$(scutil --get ComputerName)" do apply_settings
}

# Run steps
main() {
  (($#)) || set -- homebrew repo packages config shell github macos
  local step
  for step; do
    ((${+functions[$step]} == 0)) && error "Unknown step: $step" && exit 1
    $step
  done
  success "Completed!"
}

main "$@"
