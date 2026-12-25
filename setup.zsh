#!/usr/bin/env zsh

# =============================================================================
# Dotfiles Setup
# =============================================================================
# Homebrew, packages, configs and macOS defaults.
# Usage: curl -fsSL https://git.io/suzel-dotfiles | zsh -s (full install)
#        ./setup.zsh config packages (single steps)
# Steps: homebrew repo packages config shell github macos handy
# =============================================================================

set -euo pipefail

# Constants
readonly DOTFILES="$HOME/Projects/dotfiles"
readonly REPO_URL="https://github.com/suzel/dotfiles.git"
readonly GH_RAW="https://raw.githubusercontent.com"
readonly BREW_URL="$GH_RAW/Homebrew/install/HEAD/install.sh"
readonly CODE_USER="$HOME/Library/Application Support/Code/User"
readonly HANDY="$HOME/Library/Application Support/com.pais.handy"
readonly SECRETS="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Secrets"
# Same as .zshenv, so brew saves tap trust where later shells read it
export XDG_CONFIG_HOME="$HOME/.config"

# Logging
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
warn() { echo "\033[0;33m⚠️  $*\033[0m" >&2; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap: report and exit
failed=0
TRAPZERR() { error "Error at ${funcfiletrace[1]}" && exit 1; }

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
  prompts ~/.claude/guides

  # VS Code
  config/vscode/argv.json ~/.vscode/argv.json
  config/vscode/settings.json $CODE_USER/settings.json
  config/vscode/keybindings.json $CODE_USER/keybindings.json
  config/vscode/tasks.json $CODE_USER/tasks.json

  # Zed
  config/zed/settings.json ~/.config/zed/settings.json
  config/zed/keymap.json ~/.config/zed/keymap.json
  config/zed/tasks.json ~/.config/zed/tasks.json

  # Handy
  config/handy/hooks/paragraphs.swift $HANDY/hooks/paragraphs.swift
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

# Link configs
config() {
  info "Linking config files and scripts..."
  local i src dst
  for ((i = 1; i < ${#links}; i += 2)); do
    src=${links[i]} dst=${links[i + 1]}
    mkdir -p "${dst:h}"
    [[ -e $dst && ! -L $dst ]] && rm -rf "$dst"
    ln -sfn "$DOTFILES/$src" "$dst"
  done
  mkdir -p ~/Scripts
  ln -sf $DOTFILES/scripts/*.zsh ~/Scripts/
  rm -f ~/Scripts/*(N-@) ~/.claude/*(N-@)
}

# Install Brewfile packages
packages() {
  info "Installing Brewfile packages (quiet, may take a while)..."
  local brewfile="$DOTFILES/config/brew/Brewfile"
  [[ $(mdutil -s /) == *"Indexing enabled"* &&
    $(sysctl -n kern.hv_vmm_present) == 0 ]] ||
    export HOMEBREW_BUNDLE_MAS_SKIP="$(awk '/^mas / {print $NF}' "$brewfile")"
  local -x HOMEBREW_NO_AUTO_UPDATE=1
  brew bundle -q --file="$brewfile" || {
    warn "Some packages failed, re-run: dotfiles packages"
    failed=1
  }
  brew cleanup --prune=all >/dev/null
  brew autoupdate delete >/dev/null
  mkdir -p ~/Library/LaunchAgents
  brew autoupdate start 03:00 --upgrade --cleanup --ac-only \
    --notify-on-error &>/dev/null
}

# Set login shell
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

# SSH key from iCloud, or GitHub login and signing key
github() {
  info "Setting up GitHub..."
  local scope=admin:ssh_signing_key backup="$SECRETS/ssh/id_ed25519"
  mkdir -p ~/.ssh
  if [[ -f $backup ]]; then
    [[ -f ~/.ssh/id_ed25519 ]] || cp -p "$backup" "$backup.pub" ~/.ssh/
  else
    gh auth status &>/dev/null ||
      gh auth login -h github.com -p ssh -w -s $scope </dev/tty
    [[ $(gh auth status 2>&1) == *$scope* ]] ||
      gh auth refresh -h github.com -s $scope </dev/tty
    gh ssh-key add ~/.ssh/id_ed25519.pub --type signing \
      --title "$(scutil --get ComputerName)"
  fi
  chmod 700 ~/.ssh
  grep -qx '  UseKeychain yes' ~/.ssh/config 2>/dev/null ||
    print -r -- $'\nHost *\n  UseKeychain yes\n  AddKeysToAgent yes' \
      >>~/.ssh/config
  ssh-add --apple-use-keychain ~/.ssh/id_ed25519 </dev/tty
}

# macOS defaults, Rex settings
macos() {
  info "Applying macOS settings..."
  zsh "$DOTFILES/scripts/defaults.zsh" || failed=1
  xattr -drs com.apple.quarantine /Applications/Rex.app
  open -ga Rex
  local name=$(scutil --get ComputerName)
  for _ in {1..60}; do
    rex -C "$name" do apply_settings &>/dev/null && return
    sleep 1
  done
  rex -C "$name" do apply_settings
}

# Handy hook, speech model, settings
handy() {
  info "Setting up Handy (downloads a 900 MB model once)..."
  local store="$HANDY/settings_store.json" merged
  swiftc -O -o "$HANDY/hooks/transcription" "$HANDY/hooks/paragraphs.swift"
  uvx hf download handy-computer/whisper-large-v3-turbo-gguf \
    whisper-large-v3-turbo-Q8_0.gguf \
    --revision 5eaf945c7978e564bae5b28a5b1639dd93c2bfb1 >/dev/null
  [[ -f $store ]] || {
    xattr -drs com.apple.quarantine /Applications/Handy.app
    print '{}' >"$store"
  }
  pkill -x handy && sleep 1
  merged=$(jq -s '.[0] * .[1]' "$store" "$DOTFILES/config/handy/settings.json")
  print -r -- "$merged" >"$store"
  open -ga Handy
}

# Run steps
main() {
  (($#)) || set -- homebrew repo packages config shell github macos handy
  local step
  for step; do
    ((${+functions[$step]} == 0)) && error "Unknown step: $step" && exit 1
    $step
  done
  ((failed)) && error "Completed with errors, see above." && exit 1
  success "Completed!"
  info "Log out and back in to finish."
}

main "$@"
