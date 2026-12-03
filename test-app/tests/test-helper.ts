import Application from 'test-app/app'
import config from 'test-app/config/environment'
import * as QUnit from 'qunit'
import { setApplication } from '@ember/test-helpers'
import { setup } from 'qunit-dom'
import { start as qunitStart, setupEmberOnerrorValidation } from 'ember-qunit'
// Gives each harness method a `should`: `await spec.text('title').should.equal('Orders')`.
import '@harnessed-ts/should/register'

export function start() {
  setApplication(Application.create(config.APP))
  setup(QUnit.assert)
  setupEmberOnerrorValidation()
  // A `should` assertion throws when it fails, but QUnit does not count it. So a test that
  // asserts only with `should` must not fail as a test with no assertions.
  QUnit.hooks.afterEach(function (assert) {
    if (QUnit.config.current.assertions.length === 0) assert.expect(0)
  })
  qunitStart()
}
