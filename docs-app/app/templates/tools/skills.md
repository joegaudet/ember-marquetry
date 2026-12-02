# Skills

`@ember-marquetry/skills` installs the Marquetry skill for code agents into a repository. The
skill teaches an agent how to write a catalog, a registry component, a `<Render>` call and a
test.

```bash
npx @ember-marquetry/skills            # writes .claude/skills/marquetry/SKILL.md
npx @ember-marquetry/skills --dry-run  # shows what it would write
```

Run it again after you upgrade Marquetry. It replaces the older copy, and it does not change the
other skills in `.claude/skills/`.

From code:

```ts
import { install } from '@ember-marquetry/skills'

install(repoPath)
```

The package runs in Node, so this page has no live example.
