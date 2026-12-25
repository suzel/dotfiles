# suzel's dotfiles

This repository sets up my Mac with one script, `setup.zsh`.
It installs my apps and command line tools with Homebrew.
It links the settings of each tool, such as Zsh, Git, VS Code and Claude Code.
It also signs in to GitHub and applies my macOS settings.
Settings are linked, not copied, so an edit here changes my live Mac, and apps can edit this repo.
The goal is a Mac that is ready after one run, with nothing set by hand.

## Project Structure

```text
setup.zsh           # sets up the Mac
config/             # tool settings
prompts/            # agent guides
scripts/            # zsh scripts
```

## Commands

- Run single setup steps with `./setup.zsh config packages`, only in the VM.
- Test in the existing VM with `scripts/test-vm.zsh reuse`, or the "Dotfiles: Test VM" task.
- Test in a clean VM with `scripts/test-vm.zsh fresh`.

## Rules

- Never run `setup.zsh` or any script except `test-vm.zsh` on the host: they change the system.
- Write for macOS only, with zsh and BSD tools, and no GNU flags.
- Follow `prompts/zsh.md` for zsh scripts.
- Keep it minimal, with no unrequested options, helpers or abstractions.
- Make every script safe to rerun: a second run changes nothing.
- Make every setup step work without a terminal, except `github`.
- Add every new config file to `links` in `setup.zsh`.

## Checking

- After each zsh edit, lint with `zsh -n <file>`.
- Then format with `shfmt -w -ln zsh -ci -i 2 <file>`.
- After changing `setup.zsh`, the Brewfile or a script, ask before running `reuse`, then `fresh`.
- The VM test does not run `security.zsh`, so only lint it.
- Finish only when these checks pass.

## Testing

- The test runs every setup step in a Tart VM, except `github`, which needs a browser login.
- It uses the working tree, so uncommitted changes are tested too.
- The tree is shared read-only, so apps in the VM can't write into this repo.
- The VM reboots before `macos`: Rex can't see fonts installed over SSH until the next login.
- Never delete the Tart image or run `tart prune` without asking: a new download takes an hour.
- For a lost image, run `tart import ~/VMs/golden-gate-vanilla.tvm dotfiles-test`.
- Then run `tart set dotfiles-test --disk-size 150` and test with `reuse`, not `fresh`.
- The `dotfiles-test` VM is safe to delete, the test creates it again.

## Known Issues

- `chsh` asks for a password in the terminal, so use `sudo chsh -s <shell> $USER`.
- `brew autoupdate start` fails on a new Mac until `~/Library/LaunchAgents` exists.
- App Store apps wait forever for a sign-in in a VM, so skip them there.
- A downloaded app waits for a prompt on first open, so remove its quarantine with `xattr -drs`.
- Rex reads `init.lua` changes only after both the app and `rex server` restart.
- Handy saves API keys in its settings file, so `handy` merges ours into it instead of linking.
- Rex connects slowly and can drop the first connection, so keep the retry in `macos`.

## Git

- Write each commit message in English, as one short sentence.
- Follow Conventional Commits, with the tool or setup step as the scope.
- Keep each commit to one change.
- Commit only your own edits and never secrets, because apps also write into this repo.
- Commit only after the checks pass.
- Never force-push or rewrite pushed history.
- Push only when I ask.

## References

- [Rex Lua scripts](https://www.superlogical.com/rex/docs/automate/lua-scripts)
- [macOS defaults](https://macos-defaults.com)
- [Tart documentation](https://tart.run/quick-start/)
- [Homebrew Bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile)
- [Zsh manual](https://zsh.sourceforge.io/Doc/Release/)
- [Zed config](https://zed.dev/docs/configuring-zed)
- [Starship config](https://starship.rs/config/)
