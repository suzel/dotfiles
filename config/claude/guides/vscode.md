# VS Code

## Snippets

- Snippets live in `*.code-snippets.ejs` templates in ~/Projects/suzel-sv/features/ and are
  written into each project's .vscode/. The global snippets folder stays empty.
- Prefix `area::name` (`kit::load`), name `Area Thing` (`Kit Load`). Grep the templates before
  adding one: prefixes and names must be unique.
- Key order: `scope`, `prefix`, other fields, `body`. Always set `scope` and a one-line
  `description`.
- A template for a fixed file name sets `isFileTemplate: true` and `include` to that name.
- Body code follows its language's guide, but GitHub Actions stay on version tags (`@v7`).
- Every path, package or URL a body refers to must exist.
- Indent with `\t`. Text built by a `${VAR/regex/format/}` transform gets 2 spaces instead.
- Escape a literal `$` as `\\$`, e.g. `\\$state`, or VS Code reads it as a variable.
- Number tab stops in fill order and end with `$0`. Offer known values as `${1|a,b|}`; derive a
  repeated name with a transform instead of asking twice.
- Steps after inserting go in short `TODO:` comments. Comments are English, one line.
- After changes, check each file still parses as JSON with comments.

## Tasks

- A `command` array runs as one line joined by spaces: end each statement with `;`.
- Set zsh with `"shell": { "executable": "/bin/zsh", "args": ["-c"] }`.
- Fixed values go in `options.env`. Its entries can't refer to each other.
- Variables such as `${workspaceFolder}` work only in `command`, `args` and `options`.

## Settings

- User settings, keybindings, tasks and argv.json live in the dotfiles at config/vscode/,
  linked into place: edit them there.
- A setting only one project needs goes in its .vscode/settings.json.
- Keep settings.json's layout: settings grouped by prefix under a `// Area` comment, groups and
  keys in alphabetical order, a blank line between groups, `[language]` overrides last under
  `// Language Overrides`.

## Extensions

- Install with a sorted `vscode "publisher.name"` line in the dotfiles Brewfile, not
  `code --install-extension`.
- Extensions a project needs go in its .vscode/extensions.json recommendations.
