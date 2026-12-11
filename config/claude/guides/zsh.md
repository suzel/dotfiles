# Zsh scripts

## Rules

- Minimalism first: fewest lines that work.
- No unrequested options, flags or helpers.
- Zsh builtins over external tools. Data via `print -r --`.
- macOS only: BSD tools, no GNU flags.
- Safe to rerun. Never delete via empty variables.
- Call `sudo` inside, never run as root.
- New scripts get `chmod +x`.

## Format

- Max 80 columns. One-line conditionals over if blocks.
- Start: shebang, strict mode, readonly UPPER_SNAKE constants.
- Then logs: info, warn, error, success.
- Then error trap, required command checks, steps.
- Function variables: local, lowercase.
- Short comment above each function. None inside.
- Format with `shfmt -w -ln zsh -ci -i 2`. Lint with `zsh -n`.
