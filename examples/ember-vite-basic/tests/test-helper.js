import Application from 'ember-vite-basic/app'
import config from 'ember-vite-basic/config/environment'
import * as QUnit from 'qunit'
import { setApplication } from '@ember/test-helpers'
import { setup } from 'qunit-dom'
import { start as qunitStart, setupEmberOnerrorValidation } from 'ember-qunit'
// Gives each harness method a `should`: `await spec.read('fallbacks').should.eql([])`.
import '@harnessed-ts/should/register'

export function start() {
  setApplication(Application.create(config.APP))
  setup(QUnit.assert)
  setupEmberOnerrorValidation()
  qunitStart()
}
