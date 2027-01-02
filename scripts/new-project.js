#!/usr/bin/env node
// Makes a new project: lists the template/* branches of the sveltekit-project
// repo on GitHub, clones the chosen one into $PROJECTS_DIR, runs its setup and
// opens it in VS Code.
// Usage: new-project
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { createRequire } from 'node:module';

// From the Brewfile; import doesn't look in the global packages
const p = createRequire('/opt/homebrew/lib/node_modules/')('@clack/prompts');

const REPO = 'https://github.com/suzel/sveltekit-project.git';
const { PROJECTS_DIR } = process.env;

// What the list shows for each template; a new one shows its branch's name
const KINDS = {
  cloudflare: 'App on Cloudflare   accounts and data, no server to manage',
  node: 'App on my server    accounts and data, with Docker',
  static: 'Website             pages only, no accounts or database'
};

function stop(message) {
  p.cancel(message);
  process.exit(1);
}

/** Runs a program in this terminal, and ends the script if it fails */
function run(program, args, cwd) {
  if (spawnSync(program, args, { cwd, stdio: 'inherit' }).status === 0) return;
  const rest = cwd ? `: go on in ${cwd}, or delete it` : '';
  stop(`Stopped at ${program} ${args.join(' ')}${rest}`);
}

if (!PROJECTS_DIR) stop('Set PROJECTS_DIR to the folder of your projects');

p.intro('New project from a template');
const { stdout } = spawnSync('git', ['ls-remote', '--heads', REPO, 'template/*'], {
  stdio: ['inherit', 'pipe', 'inherit'],
  encoding: 'utf8'
});
const templates = [...stdout.matchAll(/refs\/heads\/template\/(.+)/g)].map(([, name]) => name);
if (!templates.length) stop(`Found no template/* branches in ${REPO}`);

const { template, name } = await p.group(
  {
    template: () =>
      p.select({
        message: 'What kind of project is it?',
        options: templates.map((value) => ({ value, label: KINDS[value] ?? value }))
      }),
    name: () =>
      p.text({
        message: `New folder in ${PROJECTS_DIR}`,
        placeholder: 'my-site',
        validate(name = '') {
          if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(name)) return 'Use a-z, 0-9 and -';
          if (existsSync(`${PROJECTS_DIR}/${name}`)) return 'It exists already';
        }
      })
  },
  { onCancel: () => stop('Nothing was made') }
);

const folder = `${PROJECTS_DIR}/${name}`;
// The setup starts a new history, so the last commit is enough
run('git', ['clone', '-q', '--depth', '1', '-b', `template/${template}`, REPO, folder]);
run('pnpm', ['install'], folder);
run('pnpm', ['project:setup'], folder);
run('code', [folder]);
