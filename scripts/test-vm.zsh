#!/usr/bin/env zsh

# =============================================================================
# Dotfiles VM Test
# =============================================================================
# Runs every setup.zsh step but github in a Tart VM, over SSH with no TTY.
# Shares this working tree read-only, uncommitted changes included.
# Usage: test-vm.zsh [reuse|fresh] (also run by: "Dotfiles: Test VM" task)
# Requires: tart
# =============================================================================

set -euo pipefail

# Constants
readonly DOTFILES="${0:A:h:h}"
readonly VM=dotfiles-test
readonly IMAGE=ghcr.io/cirruslabs/macos-golden-gate-vanilla:latest
readonly BACKUP=~/VMs/golden-gate-vanilla.tvm
readonly SHARE="'/Volumes/My Shared Files/dotfiles'"
readonly SETUP="zsh Projects/dotfiles/setup.zsh"

# Logging
info() { echo "\033[0;34mℹ️  $*\033[0m"; }
error() { echo "\033[0;31m❌️ $*\033[0m" >&2; }
success() { echo "\033[0;32m✅ $*\033[0m"; }

# Error trap: report and exit
TRAPZERR() { error "Error at ${funcfiletrace[1]}" && exit 1; }

((${+commands[tart]})) || { error "tart not found" && exit 1; }

# Runs a command in the VM
vm() {
  ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    admin@$ip "$@"
}

# Waits until the VM is up with the share mounted
wait_vm() {
  until vm test -d $SHARE 2>/dev/null; do sleep 5; done
}

# Answer the SSH password prompt without a terminal
export SSH_ASKPASS=$(mktemp) SSH_ASKPASS_REQUIRE=force
print -r -- $'#!/bin/sh\necho admin' >$SSH_ASKPASS
chmod +x $SSH_ASKPASS

info "Starting $VM..."
tart stop $VM 2>/dev/null || true
if [[ ${1:-reuse} == fresh ]] || ! tart get $VM &>/dev/null; then
  if [[ -f $BACKUP ]] && ! tart list --source oci -q | grep -qx $IMAGE; then
    tart import $BACKUP $VM --overwrite
  else
    tart clone $IMAGE $VM --concurrency 16 --overwrite
  fi
  tart set $VM --disk-size 150
fi
tart run $VM --dir="dotfiles:${DOTFILES}:ro" &|
ip=$(tart ip $VM --wait 300)
wait_vm

info "Running setup..."
vm mkdir -p Projects '&&' ln -sfn $SHARE Projects/dotfiles
vm 'echo Defaults verifypw=any | sudo tee /etc/sudoers.d/vm;' \
  $SETUP homebrew repo packages config shell

info "Rebooting before macos..."
vm sudo shutdown -r now || true
sleep 30
wait_vm
sleep 60
vm $SETUP homebrew macos handy
success "VM test passed!"
