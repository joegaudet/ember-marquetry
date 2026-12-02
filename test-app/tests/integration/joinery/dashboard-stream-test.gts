import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, rerender, settled, waitUntil } from '@ember/test-helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { z } from 'zod'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { Generation, Render, type ActionEvent } from '@ember-marquetry/ember'
import {
  ButtonHarness,
  CardHarness,
  SelectHarness,
  TableHarness,
} from '@ember-joinery/test-support'
import { catalog as joinery, registry } from '@ember-marquetry/joinery'
import { DashboardPageHarness, GridHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness, scriptedStream } from '@ember-marquetry/test-support'

const catalog = mergeCatalogs(
  joinery,
  defineCatalog({
    components: {},
    actions: {
      refresh: {
        description: 'Loads the orders of a region again.',
        params: z.strictObject({ region: z.string() }),
      },
    },
  }),
)

const add = (id: string, value: object) => ({ op: 'add', path: `/elements/${id}`, value })

module('Integration | joinery | a streamed dashboard', function (hooks) {
  setupRenderingTest(hooks)

  test('a dashboard builds from a stream, binds a control and runs an action', async function (assert) {
    const generation = new Generation({ owner: this.owner, catalog })
    const stream = scriptedStream()
    const events: ActionEvent[] = []
    const actions = {
      refresh: (params: Record<string, unknown>) => `loaded ${String(params['region'])}`,
    }
    const onAction = (event: ActionEvent) => void events.push(event)
    await render(
      <template>
        <Render
          @spec={{generation.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{generation.isStreaming}}
          @actions={{actions}}
          @onAction={{onAction}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'page' })
    stream.push({ op: 'add', path: '/state', value: { region: 'eu', orders: [] } })
    stream.push(
      add('page', {
        type: 'DashboardPage',
        props: { title: 'Orders', description: { $template: 'Region: ${/region}' } },
        children: ['grid'],
        slots: { actions: ['region', 'refresh'], metrics: ['revenue', 'count'] },
      }),
    )
    stream.push(
      add('region', {
        type: 'Select',
        props: {
          label: 'Region',
          hideLabel: true,
          value: { $bind: '/region' },
          options: [
            { value: 'eu', label: 'Europe' },
            { value: 'us', label: 'United States' },
          ],
        },
      }),
    )
    await waitUntil(() => generation.spec.elements['region'] !== undefined)
    await rerender()

    const page = new DashboardPageHarness('page')
    assert.strictEqual(page.title, 'Orders')
    assert.strictEqual(page.description, 'Region: eu')
    assert.deepEqual(harness.skeletons, ['region', 'refresh', 'revenue', 'count', 'grid'].slice(1))
    await a11yAudit()

    stream.push(
      add('refresh', {
        type: 'Button',
        props: { label: 'Refresh', variant: 'outline', icon: 'refresh-cw' },
        on: { press: { action: 'refresh', params: { region: { $state: '/region' } } } },
      }),
    )
    stream.push(
      add('revenue', { type: 'Card', props: { title: 'Revenue' }, children: ['revenue-value'] }),
    )
    stream.push(add('revenue-value', { type: 'Text', props: { text: '$52', variant: 'large' } }))
    stream.push(
      add('count', { type: 'Card', props: { title: 'Open orders' }, children: ['count-value'] }),
    )
    stream.push(add('count-value', { type: 'Text', props: { text: '2', variant: 'large' } }))
    stream.push(
      add('grid', { type: 'Grid', props: { columns: { base: 1, lg: 2 } }, children: ['list'] }),
    )
    stream.push(add('list', { type: 'Card', props: { title: 'Latest' }, children: ['table'] }))
    stream.push(
      add('table', {
        type: 'Table',
        props: {
          columns: [
            { key: 'id', label: 'Order' },
            { key: 'total', label: 'Total', align: 'end' },
          ],
          rows: { $state: '/orders' },
          bogus: true,
        },
      }),
    )
    stream.push({ op: 'add', path: '/state/orders/-', value: { id: 'A1', total: 40 } })
    stream.push({ op: 'add', path: '/state/orders/-', value: { id: 'A2', total: 12 } })
    stream.end()
    await settled()

    assert.deepEqual(harness.skeletons, [])
    assert.deepEqual(harness.fallbacks, [])
    assert.deepEqual(generation.errors, [])
    assert.true(page.metrics?.contains(new CardHarness('count').element))
    assert.strictEqual(new CardHarness('revenue').title, 'Revenue')
    assert.strictEqual(new GridHarness('grid').columns, 2)
    assert.deepEqual(new TableHarness('table').rows, [
      ['A1', '40'],
      ['A2', '12'],
    ])
    await a11yAudit()

    const region = new SelectHarness('region')
    await region.select('us')
    assert.strictEqual(page.description, 'Region: us', 'the control writes the state')

    await new ButtonHarness('refresh').click()
    assert.deepEqual(
      events.map(event => [event.action, event.params, event.result]),
      [['refresh', { region: 'us' }, 'loaded us']],
    )
    await a11yAudit()
  })
})
