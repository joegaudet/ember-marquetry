import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { IconHarness, ResizableHarness } from '@ember-joinery/test-support'
import { checkAreas, createJoineryCatalog } from '@ember-marquetry/joinery'
import { GridAreasHarness, GridHarness, StackHarness } from '@ember-marquetry/joinery/test-support'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../helpers/joinery.gts'

const text = (value: string) => ({ type: 'Text', props: { text: value } })

/** Each string in a value, at each depth. */
function strings(value: unknown): string[] {
  if (typeof value === 'string') return [value]
  return value && typeof value === 'object' ? Object.values(value).flatMap(strings) : []
}

module('Integration | joinery | layout parts', function (hooks) {
  setupRenderingTest(hooks)

  test('Stack is a column with a gap by default', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Stack', children: ['a', 'b'] },
      a: text('One'),
      b: text('Two'),
    })
    const stack = new StackHarness('root')

    assert.strictEqual(stack.direction, 'column')
    assert.strictEqual(stack.gap, 16)
    assert.strictEqual(stack.align, 'stretch')
    assert.false(stack.wraps)
    assert.true(stack.element.contains(scene.harness.find('b')))
    assert.deepEqual(scene.harness.fallbacks, [])
    await a11yAudit()
  })

  test('Stack maps its props to flex CSS', async function (assert) {
    await renderSpec({
      root: {
        type: 'Stack',
        props: { direction: 'row', gap: 2, align: 'center', justify: 'between', wrap: true },
        children: ['a'],
      },
      a: text('One'),
    })
    const stack = new StackHarness('root')

    assert.strictEqual(stack.direction, 'row')
    assert.strictEqual(stack.gap, 8)
    assert.strictEqual(stack.align, 'center')
    assert.strictEqual(stack.justify, 'space-between')
    assert.true(stack.wraps)
    await a11yAudit()
  })

  test('Stack accepts a value for each breakpoint', async function (assert) {
    await renderSpec({
      root: {
        type: 'Stack',
        props: { direction: { base: 'column', md: 'row' }, gap: { base: 2, xl: 6 } },
        children: ['a'],
      },
      a: text('One'),
    })
    const stack = new StackHarness('root')
    const style = stack.element.style

    assert.strictEqual(style.getPropertyValue('--mq-direction-base'), 'column')
    assert.strictEqual(style.getPropertyValue('--mq-direction-sm'), 'column')
    assert.strictEqual(style.getPropertyValue('--mq-direction-md'), 'row')
    assert.strictEqual(style.getPropertyValue('--mq-gap-lg'), '0.5rem')
    // The test window is 1440 pixels wide: the `xl` values apply.
    assert.strictEqual(stack.direction, 'row')
    assert.strictEqual(stack.gap, 24)
    await a11yAudit()
  })

  test('Stack with a prop that is not valid is repaired', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Stack', props: { direction: 'diagonal', gap: '3', colour: 'red' } },
    })
    const stack = new StackHarness('root')

    assert.strictEqual(stack.direction, 'column', 'the bad direction is removed')
    assert.strictEqual(stack.gap, 12, 'the text "3" becomes a number')
    assert.deepEqual(scene.harness.fallbacks, [])
    await a11yAudit()
  })

  test('Grid has equal columns', async function (assert) {
    await renderSpec({
      root: { type: 'Grid', props: { columns: { base: 1, md: 3 }, gap: 2 }, children: ['a', 'b'] },
      a: text('One'),
      b: text('Two'),
    })
    const grid = new GridHarness('root')

    assert.strictEqual(grid.columns, 3)
    assert.strictEqual(grid.gap, 8)
    assert.strictEqual(grid.element.style.getPropertyValue('--mq-columns-base'), '1')
    await a11yAudit()
  })

  test('Grid refuses a column count out of the range', async function (assert) {
    await renderSpec({ root: { type: 'Grid', props: { columns: 40 } } })

    assert.strictEqual(new GridHarness('root').columns, 1, 'the prop is removed')
  })

  test('Split renders a resizable pane for each SplitPane', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Split', props: { withHandle: true }, children: ['left', 'right'] },
      left: { type: 'SplitPane', props: { size: 30 }, children: ['a'] },
      right: { type: 'SplitPane', props: { size: 70 }, children: ['b'] },
      a: text('Left'),
      b: text('Right'),
    })
    const split = new ResizableHarness('root')

    assert.strictEqual(split.orientation, 'horizontal')
    assert.strictEqual(split.panels.length, 2)
    assert.strictEqual(split.handles.length, 1)
    assert.deepEqual(split.sizes.map(Math.round), [30, 70])
    await scene.harness.text('left').should.equal('Left')
    await scene.harness.text('right').should.equal('Right')

    await split.press(0, 'ArrowRight')
    assert.true(split.size(0) > 30, 'the arrow key moves the handle')
    await a11yAudit()
  })

  test('a SplitPane with no Split renders nothing', async function (assert) {
    const scene = await renderSpec({ root: { type: 'SplitPane', children: ['a'] }, a: text('A') })

    assert.false(scene.harness.has('root'))
    assert.false(scene.harness.has('a'))
    assert.deepEqual(scene.errors, [])
  })

  test('GridAreas places each GridArea', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'GridAreas',
        props: {
          areas: [
            ['head', 'head'],
            ['side', 'main'],
          ],
          columns: ['200px', 'minmax(0, 1fr)'],
          rows: ['auto', '1fr'],
          gap: 2,
        },
        children: ['h', 's', 'm'],
      },
      h: { type: 'GridArea', props: { area: 'head' }, children: ['ht'] },
      s: { type: 'GridArea', props: { area: 'side' }, children: ['st'] },
      m: { type: 'GridArea', props: { area: 'main' }, children: ['mt'] },
      ht: text('Head'),
      st: text('Side'),
      mt: text('Main'),
    })
    const grid = new GridAreasHarness('root')

    assert.deepEqual(grid.areas, [
      ['head', 'head'],
      ['side', 'main'],
    ])
    assert.strictEqual(grid.columnTracks(), '200px minmax(0px, 1fr)')
    assert.strictEqual(grid.rowTracks(), 'auto 1fr')
    assert.deepEqual(grid.shownAreas, ['head', 'side', 'main'])
    await grid.textOf(grid.area('main')).should.equal('Main')
    assert.strictEqual(getComputedStyle(grid.area('side')).gridRowStart, 'side')
    const head = grid.area('head').getBoundingClientRect()
    const side = grid.area('side').getBoundingClientRect()
    const main = grid.area('main').getBoundingClientRect()
    assert.true(head.bottom <= side.top, 'the head is above the side')
    assert.strictEqual(grid.area('side').offsetWidth, 200)
    assert.true(side.right <= main.left, 'the side is before the main')
    assert.strictEqual(scene.harness.find('m'), grid.area('main'))
    await a11yAudit()
  })

  test('GridAreas changes its areas at a breakpoint', async function (assert) {
    await renderSpec({
      root: {
        type: 'GridAreas',
        props: {
          areas: { base: [['main']], lg: [['main', 'side']] },
          columns: { lg: ['2fr', '1fr'] },
        },
        children: ['m', 's', 'x'],
      },
      m: { type: 'GridArea', props: { area: 'main' }, children: ['mt'] },
      s: { type: 'GridArea', props: { area: 'side' }, children: ['st'] },
      x: { type: 'GridArea', props: { area: 'footer' }, children: ['xt'] },
      mt: text('Main'),
      st: text('Side'),
      xt: text('Footer'),
    })
    const grid = new GridAreasHarness('root')

    assert.deepEqual(grid.areas, [['main', 'side']], 'the test window is wider than lg')
    assert.deepEqual(grid.shownAreas, ['main', 'side'])
    assert.strictEqual(
      grid.area('side').style.getPropertyValue('--mq-area-display-base'),
      'none',
      'the side does not show below lg',
    )
    assert.strictEqual(grid.area('side').style.getPropertyValue('--mq-area-display-lg'), 'block')
    assert.strictEqual(
      grid.areaElements.length,
      2,
      'a child with an area of no breakpoint does not render',
    )
    await a11yAudit()
  })

  test('GridAreas refuses areas and tracks that are not in the grammar', async function (assert) {
    const bad = [
      { areas: [['a', 'b'], ['a']] },
      { areas: [['a;b']] },
      { areas: [['a"] } body { display: none']] },
      { areas: [['url(x)']] },
      { areas: [['a']], columns: ['1fr; color: red'] },
      { areas: [['a']], columns: ['url(https://evil.test/x)'] },
      { areas: [['a']], rows: ['expression(alert(1))'] },
      { areas: [['a']], rows: ['1fr"'] },
      { areas: [['a']], columns: ['1fr} body{display:none'] },
    ]
    const catalog = createJoineryCatalog()
    for (const props of bad) {
      const fixed = catalog.repairProps('GridAreas', props)
      // Repair removes the bad prop. When the prop is necessary, the props stay not valid.
      const kept = fixed.issues.length > 0 ? '' : strings(fixed.props).join(' ')
      for (const mark of [';', 'url(', '}', 'expression(', '"']) {
        assert.false(kept.includes(mark), `${JSON.stringify(props)} keeps no "${mark}"`)
      }
      assert.strictEqual(
        fixed.issues.length > 0,
        checkAreas(props.areas) !== null,
        'only bad areas stay not valid',
      )
    }

    const scene = await renderSpec({
      root: { type: 'GridAreas', props: { areas: [['a;b']] }, children: [] },
    })
    assert.deepEqual(
      scene.harness.fallbacks,
      ['root'],
      'areas are necessary, so the fallback shows',
    )
    assert.strictEqual(scene.errors[0]?.code, 'invalid-props')

    const repaired = await renderSpec({
      root: {
        type: 'GridAreas',
        props: { areas: [['a']], columns: ['1fr; color: red'] },
        children: ['a'],
      },
      a: { type: 'GridArea', props: { area: 'a' } },
    })
    const grid = new GridAreasHarness('root')
    assert.deepEqual(repaired.harness.fallbacks, [])
    assert.strictEqual(grid.columnTracks(), 'none', 'the bad columns are removed')
    assert.strictEqual(grid.element.style.color, '')
    await a11yAudit()
  })

  test('a GridArea with a bad area name shows the fallback', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'GridAreas', props: { areas: [['a']] }, children: ['bad'] },
      bad: { type: 'GridArea', props: { area: 'a; color: red' } },
    })

    assert.deepEqual(scene.harness.fallbacks, ['bad'])
  })

  test('Text, Heading, Link, Image and Icon render plain content', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Stack', children: ['h', 't', 'l', 'i', 'icon'] },
      h: { type: 'Heading', props: { text: 'Orders', level: 3 } },
      t: { type: 'Text', props: { text: '<b>12</b> open', variant: 'muted' } },
      l: {
        type: 'Link',
        props: { text: 'Docs', href: 'https://example.com/docs', external: true },
      },
      i: { type: 'Image', props: { src: '/logo.png', alt: 'The logo' } },
      icon: { type: 'Icon', props: { name: 'check', label: 'Done' } },
    })
    const { harness } = scene

    await harness.attributeOf(harness.find('h'), 'role').should.equal('heading')
    await harness.attributeOf(harness.find('h'), 'aria-level').should.equal('3')
    // The text is not HTML.
    await harness.text('t').should.equal('<b>12</b> open')
    await new RenderHarness({ within: harness.find('t') }).countOf('b').should.equal(0)
    await harness.attributeOf(harness.find('l'), 'href').should.equal('https://example.com/docs')
    await harness.attributeOf(harness.find('l'), 'target').should.equal('_blank')
    await harness.attributeOf(harness.find('l'), 'rel').should.equal('noopener noreferrer')
    await harness.attributeOf(harness.find('i'), 'src').should.equal('/logo.png')
    await harness.attributeOf(harness.find('i'), 'alt').should.equal('The logo')
    assert.strictEqual(new IconHarness('icon').element, harness.find('icon'))
    await harness.attributeOf(harness.find('icon'), 'aria-label').should.equal('Done')
    await a11yAudit()
  })

  test('a URL that is not safe never renders', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'Stack', children: ['l', 'i'] },
      l: { type: 'Link', props: { text: 'Docs', href: 'javascript:alert(1)' } },
      i: { type: 'Image', props: { src: 'data:image/svg+xml,<svg onload=alert(1)>', alt: '' } },
    })

    assert.deepEqual(scene.harness.fallbacks, ['l', 'i'])
    await scene.harness.countOf('a').should.equal(0)
    await scene.harness.countOf('img').should.equal(0)
  })

  test('the host list of a catalog limits each URL', async function (assert) {
    const catalog = createJoineryCatalog({ urls: { hosts: ['example.com'] } })
    const scene = await renderSpec(
      {
        root: { type: 'Stack', children: ['ok', 'bad', 'relative'] },
        ok: { type: 'Link', props: { text: 'Ok', href: 'https://example.com/a' } },
        bad: { type: 'Link', props: { text: 'Bad', href: 'https://evil.test/a' } },
        relative: { type: 'Link', props: { text: 'Relative', href: '/a' } },
      },
      { catalog },
    )

    assert.deepEqual(scene.harness.fallbacks, ['bad'])
    assert.true(scene.harness.has('ok'))
    assert.true(scene.harness.has('relative'))
    await a11yAudit()
  })

  test('an icon name that is not in the map shows the fallback', async function (assert) {
    const scene = await renderSpec({ root: { type: 'Icon', props: { name: 'skull' } } })

    assert.deepEqual(scene.harness.fallbacks, ['root'])
  })
})
