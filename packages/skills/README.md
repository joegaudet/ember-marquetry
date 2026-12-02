# @ember-marquetry/skills

Installs the [Marquetry](https://joegaudet.com/ember-marquetry/) skill for code agents into a
repo. The skill teaches an agent how to write a catalog, a registry component, a `<Render>`
call and a test.

```bash
npx @ember-marquetry/skills            # writes .claude/skills/marquetry/SKILL.md
npx @ember-marquetry/skills --dry-run  # shows what it would write
```

Run it again after you upgrade Marquetry. It replaces the older copy, and it does not change
the other skills in `.claude/skills/`.

From code: `import { install } from '@ember-marquetry/skills'`, then `install(repoPath)`.
