// `ember-marquetry add` and `ember-marquetry list`: copy the Joinery components of Marquetry
// into an app, as shadcn's `add` does. The engine @ember-workbench/copy has the commands, the
// copy record marquetry.json and the updates. This file names the tool.
import { run as runTool } from '@ember-workbench/copy'

export { installCommand, unifiedDiff } from '@ember-workbench/copy'

/**
 * The tool descriptor of the Marquetry CLI. Joinery's CSS styles the copies, so the CSS note
 * names @ember-joinery/ember. An update bumps the packages of Marquetry.
 */
export const tool = {
  name: 'marquetry',
  cli: 'ember-marquetry',
  package: '@ember-joinery/ember',
  scope: '@ember-marquetry/',
  registryDir: new URL('../registry', import.meta.url),
  notes: {
    css:
      "The copies render Joinery's components: import Joinery's CSS in your app " +
      '(https://joegaudet.com/ember-joinery/guide/getting-started/installation.md).',
  },
}

/**
 * Runs the CLI. `io` has the folder, the terminal, the prompt and the installer, so the tests
 * can drive it (see @ember-workbench/copy). Resolves to the exit code.
 */
export const run = (argv, io = {}) => runTool(argv, io, tool)
