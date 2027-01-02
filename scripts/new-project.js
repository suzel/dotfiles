#!/usr/bin/env node
// Makes a new project from a template/* branch of the sveltekit-project repo on GitHub: asks about
// it and shows every answer on one screen to correct. Then it clones the template into
// $PROJECTS_DIR, writes the answers into its files and opens it in VS Code.
// Usage: new-project [--profile <name>]
// For pnpm project:test of sveltekit-project, without questions, in a clone that is there:
//        new-project --write <folder> <answers as JSON>
import { execFile, execFileSync, spawnSync } from 'node:child_process';
import { randomInt } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { homedir } from 'node:os';
import { dirname } from 'node:path';
import { parseArgs, promisify } from 'node:util';

// From the Brewfile; import doesn't look in the global packages
const p = createRequire('/opt/homebrew/lib/node_modules/')('@clack/prompts');

const REPO = 'https://github.com/suzel/sveltekit-project.git';
const PROFILES = `${homedir()}/.config/sveltekit-project/profiles.json`;
const { PROJECTS_DIR } = process.env;

// What the list shows for each template; a new one shows its branch's name
const KINDS = {
  cloudflare: ['App on Cloudflare', 'accounts and data, no server to manage'],
  node: ['App on my server', 'accounts and data, with Docker'],
  static: ['Website', 'pages only, no accounts or database']
};

const short = (path) => path.replace(homedir(), '~');

function stop(message) {
  p.cancel(message);
  process.exit(1);
}

/** The answer, or the end of the script if the question was cancelled */
function answered(answer) {
  if (p.isCancel(answer)) stop('No project was made');
  return answer;
}

/** What a program prints, or nothing if it fails */
const find = (program, ...args) =>
  promisify(execFile)(program, args).then(
    ({ stdout }) => stdout.trim(),
    () => ''
  );

/** Runs a program in this terminal, and ends the script if it fails */
function run(program, args, cwd) {
  if (spawnSync(program, args, { cwd, stdio: 'inherit' }).status === 0) return;
  const rest = cwd ? `: go on in ${cwd}, or delete it` : '';
  stop(`Stopped at ${program} ${args[0]}${rest}`);
}

// ---------- The questions ----------

const matches = (pattern, problem) => (text) => (pattern.test(text) ? undefined : problem);
// The texts go into code, JSON and HTML, where these would need escaping
const checkText = (text) =>
  !text.trim() || /["\\`<>{}$]/.test(text) ? 'Write a text without " \\ ` < > { } $' : undefined;

const QUESTIONS = {
  name: {
    message: `New folder in ${PROJECTS_DIR}`,
    placeholder: 'my-site',
    check(name) {
      if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(name)) return 'Use a-z, 0-9 and -';
      if (existsSync(`${PROJECTS_DIR}/${name}`)) return 'It exists already';
    }
  },
  title: { message: 'Site name', check: checkText },
  description: {
    message: 'What are you building? In one sentence',
    placeholder: 'A booking app for small hotels',
    check: checkText
  },
  domain: {
    message: 'Domain (empty: none yet)',
    placeholder: 'my-site.com',
    check: matches(
      /^((?!www\.)([a-z0-9-]+\.)+[a-z]{2,})?$/,
      'Write it like my-site.com, without https:// and www'
    )
  },
  language: {
    message: 'Language (the texts stay in English)',
    check: matches(/^[a-z]{2,3}-[A-Z]{2}$/, 'Write it like en-US or tr-TR')
  },
  currency: {
    message: 'Currency (the prices of the plans stay in dollars)',
    check: (text) =>
      Intl.supportedValuesOf('currency').includes(text) ? undefined : 'Write it like USD or TRY'
  },
  author: { message: 'Author name', check: checkText },
  email: {
    message: 'Author email',
    check: matches(/^[^\s@"\\`<>{}$]+@[^\s@"\\`<>{}$]+\.[a-z]{2,}$/i, 'Write an email address')
  },
  website: {
    message: 'Author website (empty: none)',
    placeholder: 'https://my-name.com',
    check: matches(/^(https?:\/\/[^\s"\\`<>{}$()]+)?$/, 'Write it with https://')
  },
  github: {
    message: 'GitHub user or organization',
    check: matches(/^[a-z0-9]+(-[a-z0-9]+)*$/i, 'Write only the name, such as my-name')
  }
};
const SWITCHES = {
  private: 'Private? No makes it open source, with the MIT license',
  sentry: 'Report server errors to Sentry?'
};

/** Shows a question with the answer so far in it */
function show(key) {
  const initialValue = answers[key];
  if (key === 'host') {
    const options = templates.map((value) => {
      const [label = value, meaning = ''] = KINDS[value] ?? [];
      return { value, label: `${label.padEnd(20)}${meaning}` };
    });
    return p.select({ message: 'What kind of project is it?', options, initialValue });
  }
  if (key in SWITCHES) return p.confirm({ message: SWITCHES[key], initialValue });
  const { check, ...question } = QUESTIONS[key];
  return p.text({
    ...question,
    initialValue,
    defaultValue: '',
    validate: (text = '') => check(text)
  });
}

// ---------- The profiles ----------

// What stays the same in every project
const KEPT = [
  'host',
  'language',
  'currency',
  'author',
  'email',
  'website',
  'github',
  'private',
  'sentry'
];
const keep = (from) =>
  Object.fromEntries(KEPT.filter((key) => key in from).map((key) => [key, from[key]]));

function readProfiles() {
  if (!existsSync(PROFILES)) return {};
  try {
    return JSON.parse(readFileSync(PROFILES, 'utf8'));
  } catch {
    stop(`Can't read ${short(PROFILES)}: fix it or delete it`);
  }
}

function writeProfiles(profiles) {
  mkdirSync(dirname(PROFILES), { recursive: true });
  writeFileSync(PROFILES, `${JSON.stringify(profiles, null, 2)}\n`);
}

/** The profile to start from, asked only if there are any */
async function pickProfile(given) {
  while (true) {
    const profiles = readProfiles();
    if (given) return profiles[given] ?? stop(`No "${given}" in ${short(PROFILES)}`);
    const list = Object.entries(profiles).map(([value, it]) => ({
      value,
      label: value,
      hint: [it.host, it.language, it.author, it.private ? 'private' : 'public']
        .filter(Boolean)
        .join(', ')
    }));
    if (!list.length) return {};

    // No name is empty, and false is none either
    const name = answered(
      await p.select({
        message: 'Start from a profile?',
        options: [
          ...list,
          { value: '', label: 'No profile' },
          { value: false, label: 'Delete a profile' }
        ]
      })
    );
    if (name !== false) return profiles[name] ?? {};

    const old = answered(
      await p.select({
        message: 'Delete which profile?',
        options: [...list, { value: '', label: 'Go back' }]
      })
    );
    if (!old) continue;
    delete profiles[old];
    writeProfiles(profiles);
    p.log.success(`Deleted ${old}`);
  }
}

// ---------- The files ----------

/** This machine's time zone if the language's country has it, else the country's largest */
function timeZone(language) {
  const here = Intl.DateTimeFormat().resolvedOptions().timeZone;
  const line = new RegExp(`^${language.slice(-2)}\\t\\S+\\t(\\S+)`, 'gm');
  const table = readFileSync('/usr/share/zoneinfo/zone.tab', 'utf8');
  const zones = [...table.matchAll(line)].map(([, zone]) => zone);
  return zones.includes(here) || !zones.length ? here : zones[0];
}

/** Replaces a text in a file, and fails when the template no longer has it */
function replace(file, from, to) {
  const text = readFileSync(file, 'utf8');
  if (!from.test(text)) throw new Error(`${file} doesn't have ${from} any more`);
  writeFileSync(
    file,
    text.replace(from, () => to)
  );
}

/** Turns a clone of a template into the project: its names, and nothing of the templates */
async function writeProject(folder, answers) {
  process.chdir(folder);
  const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
  // The templates' own repo would lose its history and its files
  const isClone =
    git('branch', '--show-current').startsWith('template/') && !git('branch', '--list', 'base');
  if (!isClone) stop(`${folder} is not a clone of a template`);

  // docs/ has the plans of the templates, .github/README.md is about them
  const ours = [
    '.gitconfig',
    '.githooks/branches',
    '.github/README.md',
    'TODO.md',
    'docs',
    'scripts/test.ts'
  ];
  for (const path of ours) rmSync(path, { recursive: true });
  replace('AGENTS.md', /## Branches\n[\s\S]*?(?=## Rules\n)/, '');
  replace('.githooks/pre-push', /# Keep the templates apart\n.*\n\n/, '');
  replace('package.json', / *"project:test".*\n/, '');
  replace('package.json', / && git config include\.path \.\.\/\.gitconfig/, '');

  if (answers.private) {
    // Only an open source project has the license and takes reports from strangers
    for (const path of ['LICENSE', 'SECURITY.md']) rmSync(path);
    replace('CONTRIBUTING.md', /\nNever report a security vulnerability.*\n/, '');
    replace('CONTRIBUTING.md', /\n## License\n[\s\S]*$/, '');
  } else {
    replace('package.json', /"private": true/, '"license": "MIT"');
  }

  // Not in every template
  if (!answers.sentry && existsSync('src/lib/server/platform/sentry.ts')) {
    // opentelemetry: Sentry's, which SvelteKit leaves out of the build
    execFileSync('pnpm', ['remove', '@sentry/sveltekit', '@opentelemetry/api'], {
      stdio: ['ignore', 'ignore', 'inherit']
    });
    rmSync('src/lib/server/platform/sentry.ts');
    rmSync('src/instrumentation.server.ts', { force: true });
    const sentry = [
      // The section of README.md, of .env.example, of src/env.ts and of the privacy page
      /^### Sentry\n[\s\S]*?(?=^### )/gm,
      /^# Sentry\nPUBLIC_SENTRY_DSN.*\n\n/gm,
      /^ *PUBLIC_SENTRY_DSN: \{\n[\s\S]*?\},\n/gm,
      /^ *\{#if PUBLIC_SENTRY_DSN\}[\s\S]*?\{\/if\}\n/gm,
      // The rest is one line each
      /^ *#.*reports of server errors:\n/gm,
      /^.*(@sentry\/|SENTRY_DSN|platform\/sentry|start Sentry|SentryHandle|Error reports).*\n/gm
    ];
    for (const file of git('grep', '-lI', 'Sentry\\|SENTRY', ':!pnpm-lock.yaml').split('\n')) {
      if (!existsSync(file)) continue;
      let text = readFileSync(file, 'utf8').replace('handleErrorWithSentry(logError)', 'logError');
      for (const part of sentry) text = text.replace(part, '');
      writeFileSync(file, text);
    }
  }

  replace('src/lib/config/locale.ts', /(?<=LOCALE = ')[^']+/, answers.language);
  replace('src/lib/config/locale.ts', /(?<=CURRENCY = ')[^']+/, answers.currency);
  replace('src/lib/config/locale.ts', /(?<=TIME_ZONE = ')[^']+/, timeZone(answers.language));
  replace('src/app.html', /(?<=<html lang=")[^"]+/, answers.language);
  replace('static/manifest.json', /(?<="lang": ")[^"]+/, answers.language);
  replace('.github/dependabot.yml', /(?<=timezone: ).+/, timeZone(answers.language));
  if (!answers.website) {
    replace('README.md', /\[Sukru Uzel\]\(.*\)/, answers.author);
    replace('static/humans.txt', /Site: .*\n/, '');
  }

  // ’ needs no escaping, unlike '
  const tidy = (text) => text.trim().replaceAll("'", '’');
  const title = tidy(answers.title);
  const description = tidy(answers.description);
  // Phones cut the name under the icon after about 12 characters: the words that fit, or the first one
  const shortName = /^.{1,12}(?= |$)/.exec(title)?.[0] ?? title.split(' ')[0];

  replace('README.md', /^A SvelteKit app with .*$/m, description);
  // The longer texts before the ones they contain
  const texts = [
    ['Sveltekit Project project', description],
    ['Sveltekit Project', title],
    ['"Sveltekit"', `"${shortName}"`],
    ['suzel/sveltekit-project', `${answers.github}/${answers.name}`],
    ['sveltekit-project', answers.name],
    ['https://sukruuzel.com', answers.website],
    ['sukru.uzel@gmail.com', answers.email],
    ['Sukru Uzel', answers.author.trim()],
    // The Cloudflare limiter's, which no other limiter of the account may have
    ["namespace: '1001'", `namespace: '${randomInt(1, 2 ** 31)}'`]
  ];
  for (const file of git('ls-files').split('\n').filter(existsSync)) {
    const before = readFileSync(file, 'utf8');
    let after = before;
    for (const [from, to] of texts) after = after.replaceAll(from, () => to);
    // The tests and the rules about them stay on example.com, which is nobody's
    if (!/^\.(claude|vscode)\/|\.(spec|e2e)\.ts$/.test(file)) {
      after = after.replaceAll('example.com', answers.domain || 'example.com');
    }
    if (after !== before) writeFileSync(file, after);
  }
  execFileSync('pnpm', ['exec', 'prettier', '--write', '.', '--log-level', 'warn'], {
    stdio: 'inherit'
  });

  // A push would go to the templates' repo with the old one
  rmSync('.git', { recursive: true });
  git('init', '-q', '-b', 'main');
  git('config', 'core.hooksPath', '.githooks');
  if (!(await find('git', 'config', 'user.email'))) {
    git('config', 'user.name', answers.author);
    git('config', 'user.email', answers.email);
  }
  git('add', '-A');
  const message = 'chore: initial commit';
  try {
    git('commit', '-q', '--no-verify', '-m', message);
    git('switch', '-q', '-c', 'dev');
  } catch {
    p.log.warn(`Git could not commit: git commit -m '${message}' on main, then make dev`);
  }
}

// ---------- The answers ----------

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: { profile: { type: 'string' }, write: { type: 'string' } }
});
const profileName = values.profile;
if (values.write) {
  await writeProject(values.write, JSON.parse(positionals[0]));
  process.exit();
}
if (!PROJECTS_DIR) stop('Set PROJECTS_DIR to the folder of your projects');

p.intro('New project');
const { stdout } = spawnSync('git', ['ls-remote', '--heads', REPO, 'template/*'], {
  stdio: ['inherit', 'pipe', 'inherit'],
  encoding: 'utf8'
});
const templates = [...stdout.matchAll(/refs\/heads\/template\/(.+)/g)].map(([, name]) => name);
if (!templates.length) stop(`Found no template/* branches in ${REPO}`);

// Found while the first questions are answered. Git may know a name only inside a repo, such as this
const finding = Promise.all([
  find('git', '-C', import.meta.dirname, 'config', 'user.name'),
  find('git', '-C', import.meta.dirname, 'config', 'user.email'),
  find('gh', 'api', 'user', '--jq', '.login, .blog')
]);

const profile = keep(await pickProfile(profileName));
const answers = {
  name: '',
  title: '',
  description: '',
  domain: '',
  language: 'en-US',
  currency: 'USD',
  private: true,
  sentry: false,
  ...profile
};

if (!templates.includes(answers.host)) answers.host = answered(await show('host'));
answers.name = answered(await show('name'));
// my-site → My Site
answers.title = answers.name.replace(
  /(^|-)(.)/g,
  (_, dash, letter) => (dash && ' ') + letter.toUpperCase()
);
for (const key of ['description', 'domain']) answers[key] = answered(await show(key));

const [author, email, account] = await finding;
const [github, blog = ''] = account.split('\n');
// GitHub takes an address without https:// too
const website = /^https?:/.test(blog) || !blog ? blog : `https://${blog}`;
const found = { author, email, github, website: QUESTIONS.website.check(website) ? '' : website };
Object.assign(answers, { ...found, ...profile });
// Nothing found, or a profile edited by hand
for (const key of ['author', 'email', 'github', 'website', 'language', 'currency']) {
  if (QUESTIONS[key].check(answers[key])) answers[key] = answered(await show(key));
}

/** The screen's lines: what each shows, and the questions it asks again */
function lines() {
  const { host, name, title, description, domain, language, currency, github, sentry } = answers;
  return [
    ['Kind', KINDS[host]?.[0] ?? host, 'host'],
    ['Site name', title, 'title'],
    ['Project name', name, 'name'],
    ['Description', description, 'description'],
    ['Domain', domain || 'none yet', 'domain'],
    ['Language', `${language}, ${currency}, ${timeZone(language)}`, 'language', 'currency'],
    [
      'Author',
      `${answers.author} <${answers.email}> ${answers.website}`,
      'author',
      'email',
      'website'
    ],
    ['GitHub', `${github}/${name}, ${answers.private ? 'private' : 'public'}`, 'github', 'private'],
    // A website has no server to report from
    ...(host === 'static' ? [] : [['Sentry', sentry ? 'on' : 'off', 'sentry']])
  ];
}

while (true) {
  const choice = answered(
    await p.select({
      message: 'Ready?',
      options: [
        {
          value: 'create',
          label: `Create the project in ${short(`${PROJECTS_DIR}/${answers.name}`)}`
        },
        ...lines().map(([label, value, ...keys]) => ({
          value: keys,
          label: `${label.padEnd(14)}${value}`
        })),
        { value: 'save', label: 'Save as a profile' }
      ]
    })
  );
  if (choice === 'create') break;
  if (choice === 'save') {
    const name = await p.text({
      message: 'Profile name (an old one with this name is replaced)',
      placeholder: 'work',
      initialValue: profileName,
      validate: (text = '') => checkText(text)
    });
    if (p.isCancel(name)) continue;
    writeProfiles({ ...readProfiles(), [name.trim()]: keep(answers) });
    p.log.success(`Saved in ${short(PROFILES)}`);
    continue;
  }
  for (const key of choice) {
    const answer = await show(key);
    // Keeps the old answer
    if (p.isCancel(answer)) break;
    answers[key] = answer;
  }
}

// ---------- The project ----------

const folder = `${PROJECTS_DIR}/${answers.name}`;
// The project starts a new history, so the last commit is enough
run('git', ['clone', '-q', '--depth', '1', '-b', `template/${answers.host}`, REPO, folder]);
run('pnpm', ['install'], folder);
await writeProject(folder, answers);
p.outro(`Ready. Next, in ${short(folder)}: pnpm project:setup && pnpm dev`);
run('code', [folder]);
