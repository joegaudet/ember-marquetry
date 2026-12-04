# Copy CLI

The `ember-marquetry` CLI copies the source of a Joinery component of Marquetry into your app. The
`add` command of shadcn does the same. You can then change the copy.

```bash
npx ember-marquetry add input
```

This command writes the source of the Input component into `app/marquetry/`. It adds the files that
the component imports and the components that it uses. It also installs the npm packages that the
copies import. The copies are TypeScript (`.gts`): your app needs TypeScript and
`@babel/plugin-transform-typescript`.

## Use a copy

Put your copy in the registry in place of the component of the package:

```ts
import { mergeRegistries } from '@ember-marquetry/ember'
import { registry } from '@ember-marquetry/joinery'
import { Input } from './marquetry/components/inputs/input'

export const myRegistry = mergeRegistries(registry, { Input })
```

When you change the schema in the copied catalog group, build your catalog from that group too. Then
the model and the renderer agree.

## Commands

```bash
ember-marquetry add [components...] [options]
ember-marquetry list
```

| Option          | Short | What it does                                                                     |
| --------------- | ----- | -------------------------------------------------------------------------------- |
| `--yes`         | `-y`  | Do not ask. Files that you changed stay as they are.                             |
| `--overwrite`   | `-o`  | Write over the files that exist.                                                 |
| `--cwd <cwd>`   | `-c`  | The folder of your app (default: the current folder).                            |
| `--all`         | `-a`  | Add each component.                                                              |
| `--path <path>` | `-p`  | Where the copies go (default: the path in `marquetry.json`, or `app/marquetry`). |
| `--silent`      | `-s`  | Show no output.                                                                  |
| `--dry-run`     |       | Show what would change, and write nothing.                                       |
| `--diff [path]` |       | Show the diffs: the first five changed files, or the one named.                  |
| `--view [path]` |       | Show the files of this version: the first five, or the one named.                |
| `--json`        |       | With `--dry-run`: show the result as one JSON object, for a script.              |

The first `add` writes `marquetry.json`: the path of the copies, the version that wrote them,
the components that you asked for, and a hash of each file that it wrote. Commit it with the
copies.

## Update

Run `add` again with the version that you want. A copy that you did not change updates. The CLI
never overwrites a copy that you changed without a question:

```bash
npx ember-marquetry@latest add input --dry-run          # which files would change
npx ember-marquetry@latest add input --diff input.gts   # what changed in one file
npx ember-marquetry@latest add input --overwrite        # take the new version
```

The CLI copies the components of the six groups. It does not copy the add-ons. It runs in Node,
so this page has no live example.
