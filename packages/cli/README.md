# ember-marquetry

Copies the Joinery components of [Marquetry](https://joegaudet.com/ember-marquetry/) into your
Ember app, and updates them, as the `add` command of shadcn does.

```bash
npx ember-marquetry add input
```

That writes the source of the Input component into `app/marquetry/`, with the files that it
imports (its catalog group, the helpers) and the components that it uses (`control-field`).
It also installs the npm packages that the copies import. The copies are yours to change.

The copies are TypeScript (`.gts`): your app needs TypeScript and
`@babel/plugin-transform-typescript`.

## Use a copy

A copy is a registry component and its catalog definition. Put your copy in the registry in
place of the component of the package:

```ts
import { mergeRegistries } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import { Input } from './marquetry/components/inputs/input'

export const myRegistry = mergeRegistries(registry, { Input })
```

When you change the schema in the copied catalog group, build your catalog from it too, so the
model and the renderer agree.

## Commands

```bash
ember-marquetry add [components...] [options]
ember-marquetry list
```

| Option          | Short | What it does                                                                    |
| --------------- | ----- | ------------------------------------------------------------------------------- |
| `--yes`         | `-y`  | Do not ask. Files that you changed stay as they are                             |
| `--overwrite`   | `-o`  | Write over the files that exist                                                 |
| `--cwd <cwd>`   | `-c`  | The folder of your app (default: the current folder)                            |
| `--all`         | `-a`  | Add each component                                                              |
| `--path <path>` | `-p`  | Where the copies go (default: the path in `marquetry.json`, or `app/marquetry`) |
| `--silent`      | `-s`  | Show no output                                                                  |
| `--dry-run`     |       | Show what would change, and write nothing                                       |
| `--diff [path]` |       | Show the diffs: the first five changed files, or the one named                  |
| `--view [path]` |       | Show the files of this version: the first five, or the one named                |
| `--json`        |       | With `--dry-run`: show the result as one JSON object, for a script              |

The first `add` writes `marquetry.json`: the path of the copies, the version that wrote them,
the components that you asked for, and a hash of each file that it wrote. Later runs read it.
Commit it with the copies.

## Update

Run `add` again with the version that you want. A copy that you did not change updates. A copy
that you changed is never overwritten without a question:

```bash
npx ember-marquetry@latest add input --dry-run          # which files would change
npx ember-marquetry@latest add input --diff input.gts   # what changed in one file
npx ember-marquetry@latest add input --overwrite        # take the new version
```

This CLI is a port of the `ember-joinery` CLI.
