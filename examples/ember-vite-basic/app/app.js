import Application from '@ember/application'
import compatModules from '@embroider/virtual/compat-modules'
import Resolver from 'ember-resolver'
import loadInitializers from 'ember-load-initializers'
import config from 'ember-vite-basic/config/environment'
// Joinery's theme (shadcn's tokens), then its component CSS, in the `joinery` cascade layer,
// so the app's own CSS always wins.
import '@ember-joinery/ember/tokens.css'
import '@ember-joinery/ember/joinery.css'
import '@ember-marquetry/joinery/marquetry.css'
import { setupMarquetryForms } from '@ember-marquetry/formwright'
import './styles/app.css'

// Formwright shows its fields with the Joinery controls.
setupMarquetryForms()

export default class App extends Application {
  modulePrefix = config.modulePrefix
  podModulePrefix = config.podModulePrefix
  Resolver = Resolver.withModules(compatModules)
}

loadInitializers(App, config.modulePrefix, compatModules)
