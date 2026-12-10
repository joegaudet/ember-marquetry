import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { CommandHarness } from '@ember-joinery/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const groups = [
  {
    label: 'Suggestions',
    items: [
      { label: 'Calendar', value: 'calendar', icon: 'calendar' },
      { label: 'Search emoji', value: 'emoji' },
      { label: 'Calculator', value: 'calculator', disabled: true },
    ],
  },
  {
    label: 'Settings',
    items: [{ label: 'Profile', value: 'profile', shortcut: '⌘P' }],
  },
]

const command = {
  root: {
    type: 'Command',
    props: {
      groups,
      label: 'Commands',
      placeholder: 'Type a command',
      selected: { $bind: '/command' },
    },
    on: {
      select: { action: 'state.set', params: { path: '/ran', value: { $state: '/command' } } },
    },
  },
}

module('Integration | joinery | Command', function (hooks) {
  setupRenderingTest(hooks)

  test('it lists the groups; a search filters by the label', async function (assert) {
    const scene = await renderSpec(command)
    const harness = new CommandHarness('root')

    assert.strictEqual(harness.element, scene.harness.find('root'))
    assert.deepEqual(harness.headings, ['Suggestions', 'Settings'])
    assert.deepEqual(harness.itemValues, ['calendar', 'emoji', 'calculator', 'profile'])
    assert.true(harness.isDisabled('calculator'))
    await scene.harness.attributeOf(harness.input, 'placeholder').should.equal('Type a command')
    await a11yAudit()

    await harness.search('emoji')
    assert.deepEqual(harness.itemValues, ['emoji'])
    await harness.search('Search')
    assert.deepEqual(harness.itemValues, ['emoji'], 'the search matches the label')
    await harness.search('zzz')
    assert.true(harness.isEmpty)
    assert.strictEqual(harness.empty?.textContent?.trim(), 'No results.')
    await a11yAudit()
  })

  test('a click or Enter writes the value, then starts select', async function (assert) {
    const scene = await renderSpec(command)
    const harness = new CommandHarness('root')

    await harness.choose('emoji')
    assert.deepEqual(scene.state, { command: 'emoji', ran: 'emoji' })

    await harness.press('ArrowDown')
    await harness.press('Enter')
    assert.strictEqual(scene.state['command'], harness.selected)
    await a11yAudit()
  })

  test('without a binding, select has the value as its detail', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'Command',
        props: { groups, emptyText: 'Nothing here.' },
        on: { select: { action: 'state.set', params: { path: '/picked', value: true } } },
      },
    })
    const harness = new CommandHarness('root')

    await harness.choose('profile')
    assert.deepEqual(scene.state, { picked: true })
    assert.strictEqual(scene.events[0]?.detail, 'profile')
    await harness.search('zzz')
    assert.strictEqual(harness.empty?.textContent?.trim(), 'Nothing here.')
    // The default name.
    await scene.harness.textOf(`label[for="${harness.input.id}"]`).should.equal('Search commands')
    await a11yAudit()
  })
})
