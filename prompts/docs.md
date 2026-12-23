# README files

A README tells a visitor what the project is and how to run it, on one or two screens. Follow this
shape, and leave out any section the project has nothing real to say in:

````md
# Project Name

[![Node.js][node-image]][node-url]
[![MIT License][license-image]][license-url]

One or two sentences: what it is and what it does.

## Requirements

- [Tool](https://example.com) (v1.2 or later)

## Installation

```sh
git clone https://github.com/<owner>/<repo>.git
cd <repo>
<install command>
```

## Usage

Start the server and open http://localhost:3000.

```sh
<start command>
```

## License

The source code is licensed under the [MIT license](LICENSE).

[node-image]: https://img.shields.io/badge/Node.js-5fa04e?style=flat-square&logo=nodedotjs&logoColor=white
[node-url]: https://nodejs.org
[license-image]: https://img.shields.io/github/license/<owner>/<repo>?color=blue&style=flat-square
[license-url]: LICENSE
````

## Sources

- Read the manifest first (`package.json`, `Cargo.toml`, `pyproject.toml`): name, description,
  required versions, scripts, main dependencies, license, homepage, and whether it is published.
- Open other files only for what it doesn't say: ports, environment variables, CI, deployment.
- If the manifest and the code disagree, trust the code and mention it.
- Never write a command, version, port or path from memory: find it in the project's files. Don't run
  the commands to test them.

## Sections

- Keep that order. Between Installation and License, use only what fits: Usage, Development, Build,
  Deployment, Documentation.
- Name sections with one or two plain words, and use `###` only when a section is long.
- The title is the project's name in words, not the repo slug.
- A website may open with a centered header: its share image, then the title, description and
  badges.
- Link the main tool the project builds on in the description. A live URL goes right below it.
- A published package or image installs with its own command (`npm install`, `docker pull`). Clone
  only what people run from source.
- Usage shows one complete example that works as pasted, and what to open or expect after it. For
  an API, that is a full request or payload.
- Documentation is a short list of links. Longer material (architecture, every option, internals)
  goes in `docs/`.
- Put what the reader must know before installing right after the description, as one GitHub alert
  (`> [!WARNING]`).
- Leave out feature lists, tables of contents, file trees, roadmaps and contributing sections
  unless asked.

## Writing

- Say what the project does, not how good it is: no "powerful", "modern" or "blazing fast".
- One short sentence before a code block, or none when the heading already says it.
- No emojis, and no bold except for the term that starts a list item.

## Badges

- Badges give the README its look: add every one that is true and useful, in this order: build,
  version, downloads, platform, main technologies, license.
- Look in `.github/workflows/` first. If a workflow tests, builds or deploys the project, its status
  is the first badge and links to its runs:
  `https://img.shields.io/github/actions/workflow/status/<owner>/<repo>/<file>.yml?style=flat-square`.
  Without one, no build badge.
- All badges are shields.io with `style=flat-square`, so they match. Technology and platform badges
  have the brand's color and its Simple Icons logo.
- shields.io can't read a private repo: there, use GitHub's own `badge.svg` for the build and static
  badges for the rest.
- One badge per line. Keep the URLs at the end of the file as `[name-image]` and `[name-url]`
  references.

## Code blocks

- Commands go in `sh` blocks without a `$` prompt, ready to paste and in the order they run.

## Checking

- License text and badge match the LICENSE file. Without one, leave both out.
- Every link opens, and every badge shows its value and logo, not an error.
