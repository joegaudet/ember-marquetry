import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { focus, render, rerender, settled, triggerKeyEvent } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { InputHarness } from '@ember-joinery/test-support'
import type { PatchOp } from '@ember-marquetry/core'
import { Generation, Render, type MarquetryError } from '@ember-marquetry/ember'
import { Inspector } from '@ember-marquetry/inspector'
import { InspectorHarness } from '@ember-marquetry/inspector/test-support'
import { catalog, registry } from '@ember-marquetry/joinery'
import { scriptedStream } from '@ember-marquetry/test-support'

/** What the app gives to the inspector: the generation, the state and the errors of `<Render>`. */
class Scene {
  readonly generation: Generation
  @tracked state: Record<string, unknown> | undefined
  @tracked errors: readonly MarquetryError[] = []

  constructor(owner: object) {
    this.generation = new Generation({ owner, catalog })
  }

  onStateChange = (state: Record<string, unknown>) => {
    this.state = state
  }
  onError = (error: MarquetryError) => {
    this.errors = [...this.errors, error]
  }
}

async function renderScene(owner: object) {
  const scene = new Scene(owner)
  const generation = scene.generation
  await render(
    <template>
      <Render
        @spec={{generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{generation.isStreaming}}
        @onStateChange={{scene.onStateChange}}
        @onError={{scene.onError}}
      />
      <Inspector
        @spec={{generation.spec}}
        @catalog={{catalog}}
        @streaming={{generation.isStreaming}}
        @patches={{generation.patches}}
        @streamErrors={{generation.errors}}
        @state={{scene.state}}
        @errors={{scene.errors}}
      />
    </template>,
  )
  return scene
}

const element = (id: string, value: unknown): PatchOp => ({
  op: 'add',
  path: `/elements/${id}`,
  value,
})

module('Integration | inspector', function (hooks) {
  setupRenderingTest(hooks)

  test('"missing" and "cycle" are readable in light and dark mode', async function (assert) {
    // A stream sends the root before its element, so each replay shows "missing" for a moment.
    const spec = {
      root: 'main',
      elements: { loop: { type: 'Stack', props: {}, children: ['loop'] } },
      state: {},
    }
    // The background of the page, so that the audit in dark mode is on a dark background.
    await render(
      <template>
        <div style="background: var(--background); color: var(--foreground); padding: 1rem;">
          <Inspector @spec={{spec}} />
        </div>
      </template>,
    )
    await new InspectorHarness()
      .textOf('[data-test-mq-inspector-node="main"]')
      .should.include('missing')

    await a11yAudit()
    document.documentElement.classList.add('dark')
    try {
      await a11yAudit()
    } finally {
      document.documentElement.classList.remove('dark')
    }
    assert.ok(true, 'no axe violation in light and dark mode')
  })

  test('it shows the tree of the spec and each patch with its line, as the stream arrives', async function (assert) {
    const scene = await renderScene(this.owner)
    const stream = scriptedStream()
    scene.generation.run(stream)
    await rerender()
    const inspector = new InspectorHarness()

    // While the stream is open, a spec with no root yet is not a problem.
    assert.deepEqual(inspector.tabs, ['Spec', 'Patches (0)', 'State', 'Problems (0)'])
    assert.strictEqual(inspector.selectedTab, 'spec')
    assert.deepEqual(inspector.tree, [])

    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push(element('main', { type: 'Stack', children: ['title', 'name'] }))
    stream.push(element('title', { type: 'Heading', props: { text: 'Profile' } }))
    stream.push('')
    stream.push(element('name', { type: 'Input', props: { label: 'Name' } }))
    stream.end()
    await settled()

    assert.deepEqual(inspector.tree, [
      { id: 'main', type: 'Stack', depth: 0 },
      { id: 'title', type: 'Heading', depth: 1 },
      { id: 'name', type: 'Input', depth: 1 },
    ])
    assert.deepEqual(inspector.spec, scene.generation.spec)

    await inspector.select('patches')
    assert.deepEqual(inspector.patches, [
      { line: 1, op: 'add', path: '/root' },
      { line: 2, op: 'add', path: '/elements/main' },
      { line: 3, op: 'add', path: '/elements/title' },
      { line: 5, op: 'add', path: '/elements/name' },
    ])
    assert.deepEqual(inspector.tabs, ['Spec', 'Patches (4)', 'State', 'Problems (0)'])
    await a11yAudit()
  })

  test('it shows the state after a change by the user', async function (assert) {
    const scene = await renderScene(this.owner)
    const stream = scriptedStream()
    scene.generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'name' })
    stream.push(
      element('name', { type: 'Input', props: { label: 'Name', value: { $bind: '/name' } } }),
    )
    stream.push({ op: 'add', path: '/state/name', value: 'Ada' })
    stream.end()
    await settled()
    const inspector = new InspectorHarness()

    await inspector.select('state')
    assert.deepEqual(inspector.state, { name: 'Ada' })

    await new InputHarness('name').fillIn('Grace')
    assert.deepEqual(inspector.state, { name: 'Grace' })
    await a11yAudit()
  })

  test('it lists the stream errors, the validation issues, the repairs and the render errors', async function (assert) {
    const scene = await renderScene(this.owner)
    const stream = scriptedStream()
    scene.generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push('not a patch')
    stream.push(element('main', { type: 'Stack', children: ['extra', 'chart'] }))
    stream.push(element('extra', { type: 'Text', props: { text: 'Hi', colour: 'red' } }))
    stream.push(element('chart', { type: 'Chart' }))
    stream.end()
    await settled()
    await rerender()
    const inspector = new InspectorHarness()

    await inspector.select('problems')
    assert.deepEqual(inspector.problems, [
      { source: 'Stream', where: 'line 2', message: 'The line is not a JSON patch operation' },
      { source: 'Validation', where: 'extra', message: inspector.problems[1]!.message },
      { source: 'Validation', where: 'chart', message: '"Chart" is not in the catalog' },
      { source: 'Repair', where: 'extra', message: 'Removed the prop "colour"' },
      { source: 'Render', where: 'chart', message: 'unknown-type: "Chart" is not in the catalog' },
    ])
    assert.strictEqual(inspector.tabs[3], 'Problems (5)')
    await a11yAudit()
  })

  test('a long panel scrolls, and the keyboard can scroll it', async function (assert) {
    const scene = await renderScene(this.owner)
    const stream = scriptedStream()
    scene.generation.run(stream)
    stream.push({ op: 'add', path: '/root', value: 'main' })
    stream.push(element('main', { type: 'Text', props: { text: 'Hi' } }))
    for (let n = 0; n < 40; n++) stream.push({ op: 'add', path: `/state/n${n}`, value: n })
    stream.end()
    await settled()
    const inspector = new InspectorHarness()

    await inspector.select('patches')
    const viewport = new InspectorHarness({ within: inspector.element }).elementAt(
      '[role="tabpanel"]:not([hidden]) [data-slot="scroll-area-viewport"]',
    )
    assert.true(viewport.scrollHeight > viewport.clientHeight, 'the panel overflows')
    await inspector.attributeOf(viewport, 'tabindex').should.equal('0')
    await a11yAudit()
  })

  test('the tabs work with the keyboard', async function (assert) {
    await renderScene(this.owner)
    const inspector = new InspectorHarness()

    await focus(inspector.trigger('spec'))
    await triggerKeyEvent(inspector.trigger('spec'), 'keydown', 'ArrowRight')
    assert.strictEqual(inspector.selectedTab, 'patches')
    assert.strictEqual(document.activeElement, inspector.trigger('patches'))
    await inspector.attributeOf(inspector.element, 'aria-label').should.equal('Marquetry inspector')
    await a11yAudit()
  })

  test('the strings come from the translator of the app', async function () {
    this.owner.register(
      'translator:main',
      { locale: 'fr', t: (message: { id: string }) => `[${message.id}]` },
      { instantiate: false },
    )
    const spec = { root: 'main', elements: { main: { type: 'Stack', children: [] } }, state: {} }
    const patches = [{ line: 1, op: { op: 'add', path: '/root', value: 'main' } as PatchOp }]
    await render(<template><Inspector @spec={{spec}} @patches={{patches}} /></template>)
    const inspector = new InspectorHarness()

    await inspector.read('label').should.equal('[marquetry.inspector.label]')
    await inspector
      .read('tabs')
      .should.eql([
        '[marquetry.inspector.tab.spec]',
        '[marquetry.inspector.tab.patches] (1)',
        '[marquetry.inspector.tab.state]',
        '[marquetry.inspector.tab.problems] (0)',
      ])
    await inspector.select('patches')
    await inspector
      .read('headers')
      .should.eql([
        '[marquetry.inspector.patch.line]',
        '[marquetry.inspector.patch.operation]',
        '[marquetry.inspector.patch.path]',
        '[marquetry.inspector.patch.value]',
      ])
    await a11yAudit()
  })
})
