import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { InputOTPHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | InputOTP', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds its value and starts the change and complete actions', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'InputOTP',
          props: { label: 'Code', value: { $bind: '/code' }, maxLength: 4 },
          on: {
            change: { action: 'state.set', params: { path: '/touched', value: true } },
            complete: { action: 'state.set', params: { path: '/done', value: true } },
          },
        },
      },
      { state: { code: '' } },
    )
    const otp = new InputOTPHarness('root')

    assert.strictEqual(otp.label, 'Code')
    assert.strictEqual(otp.maxLength, 4)
    assert.strictEqual(otp.slots.length, 4)

    await otp.typeIn('12')
    assert.strictEqual(scene.state['code'], '12')
    assert.strictEqual(scene.state['touched'], true)
    assert.strictEqual(scene.state['done'], undefined)
    await otp.typeIn('34')
    assert.strictEqual(scene.state['code'], '1234')
    assert.strictEqual(scene.state['done'], true)
    assert.true(otp.isComplete)
    await a11yAudit()
  })

  test('the digits pattern refuses a letter', async function (assert) {
    await renderSpec({ root: { type: 'InputOTP', props: { label: 'Code', maxLength: 6 } } })
    const otp = new InputOTPHarness('root')

    await otp.typeIn('1a2')
    assert.strictEqual(otp.value, '12')
    await a11yAudit()
  })
})
