---
'ember-marquetry': patch
---

`ember-marquetry` runs on `@ember-workbench/copy`, the copy engine of the Ember Workbench
libraries. The commands and their output stay the same, with these additions: `add --dry-run
--json` and `list --json` show JSON for a script, and `marquetry.json` records the version that
wrote the copies and the components that you asked for.
