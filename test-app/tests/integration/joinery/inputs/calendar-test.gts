import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CalendarHarness } from '@ember-joinery/test-support'
import { catalog } from '@ember-marquetry/joinery'
import { renderSpec } from '../../../helpers/joinery.gts'

module('Integration | joinery | Calendar', function (hooks) {
  setupRenderingTest(hooks)

  test('it binds a date string to the state and starts the change action', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'Calendar',
          props: { label: 'Delivery day', value: { $bind: '/day' } },
          on: { change: { action: 'state.set', params: { path: '/touched', value: true } } },
        },
      },
      { state: { day: '2026-03-10' } },
    )
    const calendar = new CalendarHarness('root')

    assert.strictEqual(calendar.mode, 'single')
    assert.deepEqual(calendar.selectedDays, ['2026-03-10'])
    await calendar.select('2026-03-15')
    assert.strictEqual(scene.state['day'], '2026-03-15')
    assert.strictEqual(scene.state['touched'], true)
    assert.deepEqual(calendar.selectedDays, ['2026-03-15'])
    await a11yAudit()
  })

  test('without a binding, it shows the month and keeps its own date', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Calendar', props: { label: 'Day', month: '2025-12-01' } },
    })
    const calendar = new CalendarHarness('root')

    assert.deepEqual(calendar.selectedDays, [])
    await calendar.select('2025-12-24')
    assert.deepEqual(calendar.selectedDays, ['2025-12-24'])
    assert.deepEqual(scene.state, {})
    await a11yAudit()
  })

  test('a date is a plain ISO date', function (assert) {
    assert.true(catalog.validateProps('Calendar', { label: 'D', value: '2026-02-28' }).ok)
    assert.false(catalog.validateProps('Calendar', { label: 'D', value: '2026-02-30' }).ok)
    assert.false(catalog.validateProps('Calendar', { label: 'D', value: 'tomorrow' }).ok)
  })
})
