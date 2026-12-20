# suzel's dotfiles

This repository sets up my Mac. `setup.zsh` installs the Brewfile, links each tool's settings
from `config/`, sets the login shell, signs in to GitHub and applies my macOS settings. Settings
are linked, not copied, so changes flow both ways. The goal is a Mac that is ready after one run,
with nothing set by hand, and a rerun that changes nothing.

## Project Structure

```text
setup.zsh           # entry point: homebrew repo packages config shell github macos
config/
├── brew/Brewfile   # all packages and apps
├── claude/         # Claude Code config, linked to ~/.claude
│   └── mcp.json    # MCP servers, kept but not set up yet
└── <tool>/         # one folder per tool, linked by `links` in setup.zsh
prompts/            # agent guides and skill bookmarks, linked to ~/.claude/guides
scripts/            # standalone zsh scripts, linked to ~/Scripts
.vscode/tasks.json  # "Dotfiles: Setup Mac" and "Dotfiles: Test VM" tasks
```

## Commands

- Run single setup steps with `./setup.zsh config packages` (never on the host, see Rules).
- Test in a Tart VM with the VS Code task "Dotfiles: Test VM". It runs every step but
  `github`, which needs a browser login. It shares the working tree, uncommitted changes
  included, read-only with `tart run --dir` and links it to `~/Projects/dotfiles` in the VM,
  so `repo` does not clone from GitHub. Read-only keeps apps in the VM from writing through
  the config links into this repo.
  It reboots the VM before `macos` and waits a minute after login: fonts installed over SSH
  show up only then, and Rex rejects a font it can't see.
  It asks `reuse` or `fresh`: `reuse` reruns the steps in the existing `dotfiles-test` VM,
  which is fast and checks that a rerun is safe; `fresh` clones it again. Finish with `fresh`.

## Rules

- macOS only. Zsh, BSD tools, no GNU flags.
- Follow `prompts/zsh.md` for zsh scripts.
- Keep it minimal: no unrequested options, helpers or abstractions.
- Scripts must be safe to rerun.
- A new config file needs a matching entry in `links` in `setup.zsh`.
- Do not run `setup.zsh` or `scripts/*.zsh` on the host: they change the system.

## Checking

- After each zsh edit, lint with `zsh -n <file>` and format with
  `shfmt -w -ln zsh -ci -i 2 <file>`.
- After changing `setup.zsh`, `links`, the Brewfile or a script, run "Dotfiles: Test VM".
- Every step must also run without a terminal: the VM test runs over SSH with no TTY.
- Finish only when the lint passes and, for the changes above, the VM test passes.

## macOS

What macOS and the tools do that their docs don't say:

- `chsh` asks for the password on /dev/tty: set the login shell with `sudo chsh` so it runs
  without a terminal.
- On a new Mac `~/Library/LaunchAgents` does not exist yet, and `brew autoupdate start` fails
  without it.
- mas apps need App Store sign-in and Spotlight indexing: skip them when indexing is off or
  in a VM (`sysctl kern.hv_vmm_present` is 1), where the sign-in would wait forever.
- A downloaded app's first `open` waits for a Gatekeeper prompt: remove the quarantine first
  with `xattr -drs`. Without `-s`, `-r` fails on broken symlinks inside the bundle.
- `claude mcp add-json` can't add a server turned off: it starts on in every project.
- Rex labels its app client with the ComputerName (`scutil --get ComputerName`), not
  `hostname -s`, which is "192" in the VM. A running Rex keeps its old `init.lua` until it
  and `rex server` restart. On a busy Mac its client takes more than 5 seconds to connect, so
  `macos` waits for it in `rex client ls`.

## Tart

- The VM test uses `ghcr.io/cirruslabs/macos-golden-gate-vanilla:latest`, 30 GB to download
  and 35 GB on disk. A pull takes about an hour, so keep the image.
- A backup lives at `~/VMs/golden-gate-vanilla.tvm`. Restore it with
  `tart import ~/VMs/golden-gate-vanilla.tvm <name>` instead of pulling again.
- Never run `tart delete` on the image or `tart prune` without asking: that deleted it once.
  Deleting the `dotfiles-test` VM is fine, the task recreates it.
- `tart clone` pulls a missing image with `--concurrency 16`, about twice as fast as the
  default 4. The network may drop now and then; tart retries on its own, and a stopped pull
  resumes from `~/.tart/tmp`.

## Git

- Write each commit message in English as one short sentence in Conventional Commits form, with
  the tool or setup step as the scope (`feat(macos): ...`, `chore(brew): ...`).
- Keep each commit to one change; don't mix unrelated edits.
- Commit only after the checks above pass for the files you changed.
- Never force-push or rewrite history that has been pushed.
- Push only when I ask.

## References

- [Homebrew Bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile)
- [Tart](https://tart.run/quick-start/)
- [macOS defaults](https://macos-defaults.com)
- [Zsh manual](https://zsh.sourceforge.io/Doc/Release/)
- [Starship config](https://starship.rs/config/)
- [Zed config](https://zed.dev/docs/configuring-zed)
- [Rex Lua scripts](https://www.superlogical.com/rex/docs/automate/lua-scripts)
