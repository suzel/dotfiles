#!/usr/bin/env zsh

# =============================================================================
# Fresh Mac Test
# =============================================================================
# Installs the dotfiles on a brand-new macOS VM and checks every setting.
# Usage: tests/verify.zsh        (VM: create, install twice, check)
#        tests/verify.zsh check  (only check this machine)
#
# - VMs run with Tart (openai/tools tap). Image: Cirrus Labs vanilla macOS,
#   setup done, nothing installed, user admin/admin.
# - The VM gets the host's macOS version (sw_vers), as a guest can't be newer.
#   Its image is found in Cirrus Labs' image templates on GitHub.
# - Pulled images are a cache that `tart prune` may delete, so the image is
#   kept as a local VM (<codename>-vanilla), and each test runs on a clone.
#   Backup: tart export <codename>-vanilla ~/VMs/<codename>-vanilla.tvm
# - Installs what is on GitHub with the README one-liner. The second run must
#   not fail. Steps shell and github need a password and a browser: they are
#   skipped, so the login shell check fails. Try them by hand in the VM.
# - Over SSH nobody can type the sudo password: the VM's admin already has
#   passwordless sudo, and the test also lets `sudo -v` pass without one.
# - mas apps need an App Store sign-in, which waits forever in a VM: they are
#   skipped, so the Brewfile check lists them as missing.
# - Needs about 100 GB free disk. At most 2 macOS VMs can run at once.
# =============================================================================

set -uo pipefail

readonly SELF=${0:A}
readonly DOTFILES="$HOME/Projects/dotfiles"
readonly BREWFILE="$DOTFILES/config/brew/Brewfile"
readonly CODE_USER="$HOME/Library/Application Support/Code/User"
readonly FIREFOX="$HOME/Library/Application Support/Firefox/Profiles"
readonly FF_POLICIES=/Library/Preferences/org.mozilla.firefox
readonly TEMPLATES=cirruslabs/macos-image-templates
readonly VM=dotfiles-test
readonly INSTALL="curl -fsSL https://git.io/suzel-dotfiles | zsh -s --"
readonly STEPS="homebrew repo packages config macos"

failed=0

# Log Functions
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
warn() { echo "\033[0;33m⚠️  $*\033[0m" >&2; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }
fail() { error "$*" && ((++failed)); }

# Error trap: report and continue
TRAPZERR() { fail "Error at ${funcfiletrace[1]}"; }

# =============================================================================
# Checks (run on the machine that was set up)
# =============================================================================

# Every link in setup.zsh points into the repo
check_links() {
  info "Symlinks"
  local links src dst
  eval "$(sed -n '/^links=(/,/^)/p' $DOTFILES/setup.zsh)"
  for src dst in $links; do
    [[ $(readlink $dst) == $DOTFILES/$src ]] && success "$dst" ||
      fail "$dst is not linked to $src"
  done
}

# Every one-value "defaults write" in defaults.zsh is set:
# defaults [-currentHost] write <domain> <key> -<type> <value>
check_defaults() {
  info "macOS defaults"
  local line words host domain key type want got
  joined_lines $DOTFILES/scripts/defaults.zsh | grep '^ *defaults ' |
    while read -r line; do
      words=(${(Q)${(z)line}})
      host=()
      [[ $words[2] == -currentHost ]] && host=(-currentHost) && words[2]=()
      [[ $words[2] == write && ${#words} == 6 ]] || continue
      domain=$words[3] key=$words[4] type=${words[5]#-}
      [[ $type == (bool|int|float|string) ]] || continue
      want=${(e)words[6]}
      got=$(defaults $host read $domain $key 2>/dev/null) || got=
      [[ $type == bool ]] && { [[ $want == true ]] && want=1 || want=0; }
      [[ $type == float && -n $got ]] &&
        got=$(printf %g $got) want=$(printf %g $want)
      [[ $got == $want ]] && success "$domain $key" ||
        fail "$domain $key: want '$want', got '${got:-unset}'"
    done
}

# Joins lines that end with a backslash
joined_lines() { sed -e :a -e '/\\$/N; s/\\\n//; ta' $1; }

# Every Brewfile entry is installed and up to date
check_packages() {
  info "Packages"
  local out
  out=$(brew bundle check --verbose --file=$BREWFILE 2>&1) &&
    success "Brewfile" && return
  fail "Brewfile, missing:" && print -rl -- ${(M)${(f)out}:#→*}
}

# Homebrew zsh is the login shell
check_shell() {
  info "Login shell"
  local shell=$(dscl . -read ~ UserShell)
  [[ $shell == */opt/homebrew/bin/zsh ]] && success "Homebrew zsh" ||
    fail "Login shell is ${shell#UserShell: }"
}

# Firefox policies are on and the profile is linked
check_firefox() {
  info "Firefox"
  local profiles=($FIREFOX/*.default-release(N/))
  local enabled=$(defaults read $FF_POLICIES EnterprisePoliciesEnabled 2>&1)
  [[ $enabled == 1 ]] && success "Policies" || fail "Policies are not enabled"
  [[ -L ${profiles[1]-}/user.js ]] && success "user.js" ||
    fail "user.js is not linked (profiles: ${#profiles})"
}

# Terminal's Pro profile has the custom settings
check_terminal() {
  info "Terminal"
  local settings=$(defaults read com.apple.Terminal 'Window Settings' 2>&1)
  [[ $settings == *'ScrollbackLines = 100000'* ]] && success "Pro profile" ||
    fail "Pro profile is not customized"
}

# =============================================================================
# VM (run on the host)
# =============================================================================

# Installs Tart, keeps a clean base VM of the host's macOS, makes a test clone
prepare() {
  local version=$(sw_vers -productVersion) name
  name=$(codename ${version%%.*}) ||
    { error "No Cirrus Labs image for macOS $version yet" && return 1; }
  local base=$name-vanilla
  local image=ghcr.io/cirruslabs/macos-$base:latest
  info "Preparing macOS $version ($name) VM (first time: ~30 GB download)..."
  command -v tart >/dev/null ||
    { brew trust openai/tools && brew install openai/tools/tart; }
  tart get $base &>/dev/null || tart clone $image $base || return 1
  tart stop $VM &>/dev/null || true
  tart delete $VM &>/dev/null || true
  tart clone $base $VM && tart set $VM --disk-size 150
}

# Prints the codename of the vanilla template built from macOS $1's IPSW
codename() {
  local api=https://api.github.com/repos/$TEMPLATES/contents/templates
  local raw=https://raw.githubusercontent.com/$TEMPLATES/HEAD/templates
  local files=(${(u)$(curl -fsSL $api | grep -o 'vanilla-[a-z-]*\.pkr\.hcl')})
  local file
  for file in $files; do
    [[ $(curl -fsSL $raw/$file) == *UniversalMac_$1.* ]] &&
      print -r -- ${${file#vanilla-}%.pkr.hcl} && return
  done
  return 1
}

# Starts the VM and waits until SSH answers
start() {
  info "Starting $VM..."
  tart run $VM &>/dev/null &
  ip=$(tart ip $VM --wait 300)
  for _ in {1..60}; do vm true 2>/dev/null && return || sleep 5; done
  error "No SSH on $VM" && exit 1
}

# Runs a command in the VM as admin
vm() {
  SSH_ASKPASS=$askpass SSH_ASKPASS_REQUIRE=force ssh -o LogLevel=ERROR \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    admin@$ip "$@"
}

# Installs twice in a fresh VM, then runs the checks there
test_vm() {
  local ip askpass=$(mktemp)
  local mas=(${(f)"$(awk '/^mas / {print $NF}' $BREWFILE)"})
  local install="export HOMEBREW_BUNDLE_MAS_SKIP='$mas'; $INSTALL $STEPS"
  print -r -- $'#!/bin/sh\necho admin' >$askpass && chmod +x $askpass
  prepare && start || exit 1
  vm 'echo Defaults verifypw=any | sudo tee /etc/sudoers.d/verifypw' >/dev/null
  info "Installing..."
  vm $install || fail "First install failed"
  info "Installing again (must not fail)..."
  vm $install || fail "Second install failed"
  vm 'eval "$(/opt/homebrew/bin/brew shellenv)"; zsh -s -- check' <$SELF ||
    ((failed += $?))
  rm -f -- $askpass
  info "VM still running: ssh admin@$ip (password admin)"
  info "Remove it: tart stop $VM && tart delete $VM"
}

# Runs the checks here, or the whole VM test
main() {
  if [[ ${1-} == check ]]; then
    check_links
    check_defaults
    check_packages
    check_shell
    check_firefox
    check_terminal
  else
    test_vm
  fi
  ((failed)) && error "$failed checks failed" && exit $failed
  success "All checks passed"
}

main "$@"
