import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { render, rerender, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { TOC } from '@ember/component/template-only'
import { createSpecStream, type PatchOp, type Spec } from '@ember-marquetry/core'
import {
  Render,
  type FallbackSignature,
  type MarquetryError,
  type SkeletonSignature,
} from '@ember-marquetry/ember'
import { RenderHarness } from '@ember-marquetry/test-support'
import { catalog, makeSpec } from '../fixtures/catalog'
import { registry, seenTextProps } from '../fixtures/registry.gts'

class Box {
  @tracked spec: Spec
  @tracked state: Record<string, unknown> | undefined
  @tracked streaming = false
  errors: MarquetryError[] = []
  changes: { state: Record<string, unknown>; patches: PatchOp[] }[] = []

  constructor(spec: Spec, state?: Record<string, unknown>) {
    this.spec = spec
    this.state = state
  }

  onError = (error: MarquetryError) => {
    this.errors.push(error)
  }

  record = (state: Record<string, unknown>, patches: PatchOp[]) => {
    this.changes.push({ state, patches })
  }

  control = (state: Record<string, unknown>, patches: PatchOp[]) => {
    this.record(state, patches)
    this.state = state
  }
}

const greeting = makeSpec(
  'main',
  {
    main: { type: 'Stack', children: ['field', 'hello'] },
    field: { type: 'TextInput', props: { label: 'Name', value: { $bind: '/name' } } },
    hello: { type: 'Text', props: { text: { $template: 'Hello ${/name}' } } },
  },
  { name: 'Ada' },
)

const todos = makeSpec(
  'list',
  {
    list: { type: 'Stack', repeat: { each: '/todos', key: 'id' }, children: ['row', 'edit'] },
    row: { type: 'Text', props: { text: { $template: '${$index}: ${$item/title}' } } },
    edit: { type: 'TextInput', props: { label: 'Title', value: { $bindItem: '/title' } } },
  },
  {
    todos: [
      { id: 'a', title: 'Cut' },
      { id: 'b', title: 'Glue' },
    ],
  },
)

module('Integration | Render', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders a static spec', async function (assert) {
    const spec = makeSpec('main', {
      main: { type: 'Stack', children: ['one', 'two'] },
      one: { type: 'Text', props: { text: 'First' } },
      two: { type: 'Text', props: { text: 'Second' } },
    })
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const harness = new RenderHarness()

    await harness.tagNameOf(harness.find('main')).should.equal('div')
    await harness.text('one').should.equal('First')
    await harness.text('two').should.equal('Second')
    assert.true(harness.find('main').contains(harness.find('two')))
    assert.true(harness.has('one'))
    assert.false(harness.has('three'))
    assert.deepEqual(harness.fallbacks, [])
    assert.deepEqual(harness.skeletons, [])
    await a11yAudit()
  })

  test('it renders children and slots', async function () {
    const spec = makeSpec('page', {
      page: {
        type: 'Page',
        props: { title: 'Orders' },
        children: ['body'],
        slots: { header: ['head'] },
      },
      head: { type: 'Text', props: { text: 'Header text' } },
      body: { type: 'Text', props: { text: 'Body text' } },
    })
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const harness = new RenderHarness()

    const page = new RenderHarness({ within: harness.find('page') })
    await page.textOf('[data-header]').should.equal('Header text')
    await page.textOf('[data-body]').should.equal('Body text')
    await page.textOf('[data-footer]').should.equal('')
    await a11yAudit()
  })

  test('it resolves $state, $cond and $template', async function () {
    const spec = makeSpec(
      'main',
      {
        main: { type: 'Stack', children: ['a', 'b', 'c'] },
        a: { type: 'Text', props: { text: { $state: '/user/name' } } },
        b: {
          type: 'Text',
          props: {
            text: { $cond: { gt: [{ $state: '/count' }, 1] }, $then: 'Many', $else: 'Few' },
          },
        },
        c: { type: 'Text', props: { text: { $template: '${/count} items for ${/user/name}' } } },
      },
      { user: { name: 'Ada' }, count: 3 },
    )
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const harness = new RenderHarness()

    await harness.text('a').should.equal('Ada')
    await harness.text('b').should.equal('Many')
    await harness.text('c').should.equal('3 items for Ada')
    await a11yAudit()
  })

  test('$bind reads the state and writes it', async function (assert) {
    const box = new Box(greeting)
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onStateChange={{box.record}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.inputValue(harness.find('field')).should.equal('Ada')

    await harness.fillInto(harness.find('field'), 'Grace')

    await harness.text('hello').should.equal('Hello Grace')
    assert.deepEqual(box.changes, [
      { state: { name: 'Grace' }, patches: [{ op: 'replace', path: '/name', value: 'Grace' }] },
    ])
    await a11yAudit()
  })

  test('@update has no effect for a prop with no binding', async function (assert) {
    const box = new Box(
      makeSpec('field', { field: { type: 'TextInput', props: { label: 'Name', value: 'Ada' } } }),
    )
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onStateChange={{box.record}}
        />
      </template>,
    )
    await new RenderHarness().fillInto('input', 'Grace')

    assert.deepEqual(box.changes, [])
    await a11yAudit()
  })

  test('visible hides an element while the condition is false', async function (assert) {
    const spec = makeSpec(
      'main',
      {
        main: { type: 'Stack', children: ['field', 'secret', 'open'] },
        field: { type: 'TextInput', props: { label: 'Name', value: { $bind: '/name' } } },
        secret: {
          type: 'Text',
          props: { text: 'Secret' },
          visible: { eq: [{ $state: '/name' }, 'Ada'] },
        },
        open: { type: 'Text', props: { text: 'Open' }, visible: true },
      },
      { name: 'Grace' },
    )
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const harness = new RenderHarness()
    assert.false(harness.has('secret'))
    assert.true(harness.has('open'))

    await harness.fillInto('input', 'Ada')

    await harness.text('secret').should.equal('Secret')
    assert.deepEqual(harness.fallbacks, [])
    await a11yAudit()
  })

  test('repeat renders the children for each item, with $item, $index and $bindItem', async function (assert) {
    const box = new Box(todos)
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onStateChange={{box.record}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    assert.deepEqual(
      harness.findAll('row').map(row => row.textContent.trim()),
      ['0: Cut', '1: Glue'],
    )
    assert.strictEqual(harness.findAll('list').length, 1, 'the element with repeat renders once')

    await harness.fillInto(harness.findAll('edit')[1]!, 'Clamp')

    await harness.textOf(harness.findAll('row')[1]!).should.equal('1: Clamp')
    assert.deepEqual(box.changes.at(-1)?.patches, [
      { op: 'replace', path: '/todos/1/title', value: 'Clamp' },
    ])
    await a11yAudit()
  })

  test('repeat keeps the DOM of an item when repeat.key is set', async function (assert) {
    const box = new Box(todos, todos.state)
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @state={{box.state}}
          @onStateChange={{box.control}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    // The root of the item for Glue: with repeat.key the same element moves.
    const inputOf = (index: number) =>
      new RenderHarness({ within: harness.findAll('edit')[index]! }).elementAt('input')
    const glue = inputOf(1)
    await harness.inputValue(glue).should.equal('Glue')

    box.state = {
      todos: [
        { id: 'b', title: 'Glue' },
        { id: 'c', title: 'Sand' },
        { id: 'a', title: 'Cut' },
      ],
    }
    await settled()

    assert.deepEqual(
      harness.findAll('row').map(row => row.textContent.trim()),
      ['0: Glue', '1: Sand', '2: Cut'],
    )
    assert.strictEqual(inputOf(0), glue)
    await a11yAudit()
  })

  test('uncontrolled: @defaultState is the first state', async function (assert) {
    const box = new Box(greeting)
    const defaultState = { name: 'Grace' }
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @defaultState={{defaultState}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.text('hello').should.equal('Hello Grace')

    await harness.fillInto('input', 'Edsger')

    await harness.text('hello').should.equal('Hello Edsger')
    assert.deepEqual(defaultState, { name: 'Grace' }, 'the input object does not change')
    await a11yAudit()
  })

  test('controlled: @state is the state, and @onStateChange gets each change', async function (assert) {
    const box = new Box(greeting, { name: 'Barbara' })
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @state={{box.state}}
          @onStateChange={{box.record}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.text('hello').should.equal('Hello Barbara')

    await harness.fillInto('input', 'Grace')

    // The owner did not change @state.
    await harness.text('hello').should.equal('Hello Barbara')
    assert.deepEqual(box.changes.at(-1)?.state, { name: 'Grace' })

    box.state = { name: 'Grace' }
    await settled()

    await harness.text('hello').should.equal('Hello Grace')
    await a11yAudit()
  })

  test('state patches from a later spec apply to the store, and local changes stay', async function (assert) {
    const stream = createSpecStream({
      spec: makeSpec(
        'main',
        {
          main: { type: 'Stack', children: ['field', 'hello', 'count'] },
          field: { type: 'TextInput', props: { label: 'Name', value: { $bind: '/name' } } },
          hello: { type: 'Text', props: { text: { $template: 'Hello ${/name}' } } },
          count: { type: 'Text', props: { text: { $template: 'Count ${/count}' } } },
        },
        { name: 'Ada', count: 1, old: true },
      ),
    })
    const box = new Box(stream.spec)
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onStateChange={{box.record}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.fillInto('input', 'Grace')
    box.changes.length = 0

    stream.push('{"op":"replace","path":"/state/count","value":2}\n')
    stream.push('{"op":"remove","path":"/state/old"}\n')
    box.spec = stream.spec
    await settled()

    await harness.text('count').should.equal('Count 2')
    await harness.text('hello').should.equal('Hello Grace')
    assert.deepEqual(box.changes, [
      {
        state: { name: 'Grace', count: 2 },
        patches: [
          { op: 'replace', path: '/count', value: 2 },
          { op: 'remove', path: '/old' },
        ],
      },
    ])
    await a11yAudit()
  })

  test('controlled: state patches from a later spec go to @onStateChange', async function (assert) {
    const stream = createSpecStream({
      spec: makeSpec(
        'count',
        { count: { type: 'Text', props: { text: { $template: 'Count ${/count}' } } } },
        { count: 1 },
      ),
    })
    const box = new Box(stream.spec, { count: 1 })
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @state={{box.state}}
          @onStateChange={{box.control}}
        />
      </template>,
    )
    stream.push('{"op":"replace","path":"/state/count","value":5}\n')
    box.spec = stream.spec
    await settled()

    await new RenderHarness().text('count').should.equal('Count 5')
    assert.deepEqual(box.changes, [
      { state: { count: 5 }, patches: [{ op: 'replace', path: '/count', value: 5 }] },
    ])
    await a11yAudit()
  })

  test('repair: a coerced prop and a removed prop render', async function (assert) {
    const box = new Box(
      makeSpec('main', {
        main: { type: 'Stack', children: ['coerced', 'removed'] },
        coerced: { type: 'Text', props: { text: 'Size', size: '3' } },
        removed: { type: 'Text', props: { text: 'Clean', bogus: true } },
      }),
    )
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onError={{box.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    await harness.text('coerced').should.equal('Size')
    await harness.attributeOf(harness.find('coerced'), 'data-size').should.equal('3')
    await harness.text('removed').should.equal('Clean')
    assert.deepEqual(harness.fallbacks, [])
    assert.deepEqual(box.errors, [])
    await a11yAudit()
  })

  test('fallback: unknown type, invalid props and a missing registry entry', async function (assert) {
    const box = new Box(
      makeSpec(
        'main',
        {
          main: { type: 'Stack', children: ['field', 'unknown', 'invalid', 'chart', 'good'] },
          field: { type: 'TextInput', props: { label: 'Name', value: { $bind: '/name' } } },
          unknown: { type: 'Marquee', props: {} },
          invalid: { type: 'Text', props: { text: { nested: true } } },
          chart: { type: 'Chart' },
          good: { type: 'Text', props: { text: 'Good' } },
        },
        { name: 'Ada' },
      ),
    )
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onError={{box.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    assert.deepEqual(harness.fallbacks, ['unknown', 'invalid', 'chart'])
    await harness.textOf(harness.fallback('unknown')).should.equal('This part cannot be shown.')
    await harness.text('good').should.equal('Good')
    assert.deepEqual(
      box.errors.map(error => [error.elementId, error.code]),
      [
        ['unknown', 'unknown-type'],
        ['invalid', 'invalid-props'],
        ['chart', 'missing-component'],
      ],
    )
    assert.deepEqual(box.errors[1]!.issues[0]!.path, ['text'])
    assert.true(box.errors[0] instanceof Error)

    // A second render must not report the same errors again.
    await harness.fillInto('input', 'Grace')
    box.spec = { ...box.spec }
    await settled()

    assert.strictEqual(box.errors.length, 3, '@onError runs one time for each element and cause')
    await a11yAudit()
  })

  test('streaming: a child that is not there shows a skeleton, then the child', async function (assert) {
    const stream = createSpecStream()
    stream.push('{"op":"add","path":"/root","value":"main"}\n')
    const box = new Box(stream.spec)
    box.streaming = true
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{box.streaming}}
          @onError={{box.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    assert.deepEqual(harness.skeletons, ['main'], 'the root is not there yet')

    stream.push('{"op":"add","path":"/elements/main","value":{"type":"Stack","children":["a"]}}\n')
    box.spec = stream.spec
    await settled()

    assert.deepEqual(harness.skeletons, ['a'])
    await harness.textOf(harness.skeleton('a')).should.equal('Loading')
    assert.true(harness.find('main').contains(harness.skeleton('a')))
    await a11yAudit()

    stream.push(
      '{"op":"add","path":"/elements/a","value":{"type":"Text","props":{"text":"Here"}}}\n',
    )
    box.spec = stream.spec
    box.streaming = false
    await settled()

    assert.deepEqual(harness.skeletons, [])
    await harness.text('a').should.equal('Here')
    assert.deepEqual(box.errors, [])
    await a11yAudit()
  })

  test('a missing child and a cycle show a fallback when the stream is closed', async function (assert) {
    const box = new Box(
      makeSpec('main', {
        main: { type: 'Stack', children: ['gone', 'loop', 'good'] },
        loop: { type: 'Stack', children: ['inner'] },
        inner: { type: 'Stack', children: ['loop'] },
        good: { type: 'Text', props: { text: 'Good' } },
      }),
    )
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onError={{box.onError}}
        />
      </template>,
    )
    const harness = new RenderHarness()

    assert.deepEqual(harness.fallbacks, ['gone', 'loop'])
    assert.strictEqual(harness.findAll('loop').length, 1)
    await harness.text('good').should.equal('Good')
    assert.deepEqual(
      box.errors.map(error => [error.elementId, error.code]),
      [
        ['gone', 'missing-child'],
        ['loop', 'cycle'],
      ],
    )
    await a11yAudit()
  })

  test('a root with no element shows a fallback when the stream is closed', async function (assert) {
    const box = new Box(makeSpec('main', {}))
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @onError={{box.onError}}
        />
      </template>,
    )

    assert.deepEqual(new RenderHarness().fallbacks, ['main'])
    assert.deepEqual(
      box.errors.map(error => [error.elementId, error.code]),
      [['main', 'no-root']],
    )
    await a11yAudit()
  })

  test('an empty spec renders nothing, and a skeleton while the stream is open', async function (assert) {
    const box = new Box(makeSpec(null, {}))
    await render(
      <template>
        <div data-box>
          <Render
            @spec={{box.spec}}
            @catalog={{catalog}}
            @registry={{registry}}
            @streaming={{box.streaming}}
            @onError={{box.onError}}
          />
        </div>
      </template>,
    )
    const harness = new RenderHarness()
    await harness.textOf('[data-box]').should.equal('')
    assert.deepEqual(harness.fallbacks, [])

    box.streaming = true
    await settled()

    assert.strictEqual(harness.skeletons.length, 1)
    assert.deepEqual(box.errors, [])
    await a11yAudit()
  })

  test('it renders HTML in a prop as text', async function (assert) {
    const html = '<script>window.hacked = true</script><b>bold</b><img src=x onerror="alert(1)">'
    const spec = makeSpec(
      'main',
      {
        main: { type: 'Stack', children: ['literal', 'fromState', 'button'] },
        literal: { type: 'Text', props: { text: html } },
        fromState: { type: 'Text', props: { text: { $template: 'Say ${/html}' } } },
        button: { type: 'Button', props: { label: html } },
      },
      { html },
    )
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const harness = new RenderHarness()

    assert.strictEqual(harness.find('literal').textContent, html)
    assert.strictEqual(harness.find('fromState').textContent, `Say ${html}`)
    await new RenderHarness({ within: harness.find('main') })
      .countOf('script, b, img')
      .should.equal(0)
    assert.strictEqual((window as { hacked?: boolean }).hacked, undefined)
    await a11yAudit()
  })

  test('the props object keeps its identity when a state change does not change it', async function (assert) {
    const spec = makeSpec(
      'main',
      {
        main: { type: 'Stack', children: ['field', 'fixed', 'hello'] },
        field: { type: 'TextInput', props: { label: 'Name', value: { $bind: '/name' } } },
        fixed: { type: 'Text', props: { text: { $template: 'Count ${/count}' } } },
        hello: { type: 'Text', props: { text: { $state: '/name' } } },
      },
      { name: 'Ada', count: 1 },
    )
    seenTextProps.length = 0
    await render(
      <template><Render @spec={{spec}} @catalog={{catalog}} @registry={{registry}} /></template>,
    )
    const [fixed, ada] = seenTextProps
    assert.deepEqual([fixed, ada], [{ text: 'Count 1' }, { text: 'Ada' }])

    await new RenderHarness().fillInto('input', 'Grace')

    const distinct = [...new Set(seenTextProps)]
    assert.deepEqual(distinct, [{ text: 'Count 1' }, { text: 'Ada' }, { text: 'Grace' }])
    assert.strictEqual(distinct[0], fixed, 'the props that did not change are the same object')
    await a11yAudit()
  })

  test('the built-in strings come from the translator of the app, and an argument wins', async function () {
    this.owner.register(
      'translator:main',
      { locale: 'fr', t: (message: { id: string }) => `[${message.id}]` },
      { instantiate: false },
    )
    const box = new Box(makeSpec('main', { main: { type: 'Stack', children: ['later'] } }))
    box.streaming = true
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{box.streaming}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.textOf(harness.skeleton('later')).should.equal('[marquetry.skeleton.label]')

    box.streaming = false
    await settled()
    await harness.textOf(harness.fallback('later')).should.equal('[marquetry.fallback.label]')

    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @fallbackLabel="Rien"
        />
      </template>,
    )
    await harness.textOf(harness.fallback('later')).should.equal('Rien')
    await a11yAudit()
  })

  test('@Fallback and @Skeleton replace the built-in components', async function () {
    const Fallback: TOC<FallbackSignature> = <template>
      <em ...attributes>{{@error.code}} for {{@id}}</em>
    </template>
    const Skeleton: TOC<SkeletonSignature> = <template>
      <i ...attributes>Wait for {{@id}}</i>
    </template>
    const box = new Box(makeSpec('main', { main: { type: 'Stack', children: ['later'] } }))
    box.streaming = true
    await render(
      <template>
        <Render
          @spec={{box.spec}}
          @catalog={{catalog}}
          @registry={{registry}}
          @streaming={{box.streaming}}
          @Fallback={{Fallback}}
          @Skeleton={{Skeleton}}
        />
      </template>,
    )
    const harness = new RenderHarness()
    await harness.tagNameOf(harness.skeleton('later')).should.equal('i')
    await harness.textOf(harness.skeleton('later')).should.equal('Wait for later')

    box.streaming = false
    await rerender()

    await harness.tagNameOf(harness.fallback('later')).should.equal('em')
    await harness.textOf(harness.fallback('later')).should.equal('missing-child for later')
    await a11yAudit()
  })
})
