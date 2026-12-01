'use strict'

module.exports = function (environment) {
  const ENV = {
    modulePrefix: 'ember-vite-basic',
    environment,
    rootURL: '/',
    locationType: 'history',
    EmberENV: {
      EXTEND_PROTOTYPES: false,
      FEATURES: {},
    },

    // The recorded streams that the page plays. Node reads them at build time, so the app
    // makes no request for them.
    recordings: {
      dashboard: require('../../../recordings/dashboard.json'),
      signupForm: require('../../../recordings/signup-form.json'),
    },

    APP: {},
  }

  if (environment === 'test') {
    // Testem prefers this...
    ENV.locationType = 'none'

    // keep test console output quieter
    ENV.APP.LOG_ACTIVE_GENERATION = false
    ENV.APP.LOG_VIEW_LOOKUPS = false

    ENV.APP.rootElement = '#ember-testing'
    ENV.APP.autoboot = false
  }

  return ENV
}
