import compatModules from '@embroider/virtual/compat-modules'
import { startJig } from '@jig-ts/ember'
import { harnessed } from '@jig-ts/harnessed'
// The play functions of the stories assert with `should`.
import '@harnessed-ts/should/register'
import App from 'test-app/app'
import config from 'test-app/config/environment'

void startJig({
  App,
  config,
  modules: compatModules,
  title: 'Marquetry',
  stories: import.meta.glob('../tests/stories/**/*.story.gts', { eager: true }),
  docs: import.meta.glob('../tests/stories/**/*.docs.md', { eager: true }),
  start: 'Marquetry/Introduction',
  // A story names its harness from a Marquetry test-support package, and its play function
  // drives it.
  plugins: [harnessed()],
})
