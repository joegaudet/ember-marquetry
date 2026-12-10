import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ChartHarness, PolarChartHarness } from '@ember-joinery/chart/test-support'
import { mergeCatalogs } from '@ember-marquetry/core'
import { mergeRegistries } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import { chartCatalog, chartRegistry } from '@ember-marquetry/joinery/chart'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../../helpers/joinery.gts'

const options = {
  catalog: mergeCatalogs(catalog, chartCatalog),
  registry: mergeRegistries(registry, chartRegistry),
}

// The first row has SVG attributes that Joinery reads from a row. The wrapper never passes them.
const visits = [
  {
    month: 'January',
    desktop: 186,
    mobile: 80,
    fill: 'url(https://example.com/a.svg)',
    fillOpacity: 0,
    stroke: 'red',
    strokeWidth: 9,
  },
  { month: 'February', desktop: 305, mobile: 200 },
  { month: 'March', desktop: 237, mobile: 120 },
]

const series = [
  { key: 'desktop', label: 'Desktop', color: 'chart-1' },
  { key: 'mobile', label: 'Mobile', color: 'chart-2' },
]

const browsers = [
  { browser: 'chrome', visitors: 275 },
  { browser: 'safari', visitors: 200 },
  { browser: 'unknown', visitors: 90, fill: 'url(https://example.com/a.svg)' },
]

const categories = [
  { key: 'chrome', label: 'Chrome', color: 'chart-1' },
  { key: 'safari', label: 'Safari', color: 'chart-2' },
]

module('Integration | joinery | add-ons | charts', function (hooks) {
  setupRenderingTest(hooks)

  test('BarChart draws a bar for each row of each series, with a legend and a tooltip', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'BarChart',
          props: {
            title: 'Visits by month',
            data: { $state: '/visits' },
            xKey: 'month',
            series,
            legend: true,
          },
        },
      },
      { ...options, state: { visits } },
    )
    const chart = new ChartHarness('root')

    assert.strictEqual(chart.element, scene.harness.find('root'))
    await new RenderHarness({ within: chart.element })
      .textOf('svg title')
      .should.equal('Visits by month')
    assert.deepEqual(
      chart.series.map(each => [each.key, each.type, each.fill]),
      [
        ['desktop', 'bar', 'var(--color-desktop)'],
        ['mobile', 'bar', 'var(--color-mobile)'],
      ],
    )
    assert.strictEqual(chart.bars('desktop').length, 3)
    assert.deepEqual(
      chart
        .bars('desktop')
        .map(bar => [
          bar.getAttribute('fill'),
          bar.getAttribute('fill-opacity'),
          bar.getAttribute('stroke'),
        ]),
      [
        ['var(--color-desktop)', null, null],
        ['var(--color-desktop)', null, null],
        ['var(--color-desktop)', null, null],
      ],
      'the attributes of a row are not used',
    )
    assert.deepEqual(chart.xTicks, ['January', 'February', 'March'])
    assert.deepEqual(chart.legend?.labels, ['Desktop', 'Mobile'])

    await chart.hover(1)
    assert.strictEqual(chart.tooltip?.label, 'February')
    assert.deepEqual(chart.tooltip?.names, ['Desktop', 'Mobile'])
    await a11yAudit()
  })

  test('LineChart and AreaChart draw a curve for each series, with no legend by default', async function (assert) {
    await renderSpec(
      {
        root: { type: 'Stack', props: {}, children: ['line', 'area'] },
        line: {
          type: 'LineChart',
          props: { title: 'Line', data: visits, xKey: 'month', series, curve: 'linear' },
        },
        area: {
          type: 'AreaChart',
          props: { title: 'Area', data: visits, xKey: 'month', series, stacked: true },
        },
      },
      options,
    )
    const line = new ChartHarness('line')
    const area = new ChartHarness('area')

    assert.deepEqual(
      line.series.map(each => [each.key, each.type, each.stroke]),
      [
        ['desktop', 'line', 'var(--color-desktop)'],
        ['mobile', 'line', 'var(--color-mobile)'],
      ],
    )
    assert.strictEqual(line.legend, null)
    assert.deepEqual(
      area.series.map(each => [each.key, each.type]),
      [
        ['desktop', 'area'],
        ['mobile', 'area'],
      ],
    )
    assert.ok(area.seriesFor('mobile').areaPath)
    await a11yAudit()
  })

  test('PieChart draws a sector for each row, in the colour of its category', async function (assert) {
    await renderSpec(
      {
        root: {
          type: 'PieChart',
          props: {
            title: 'Visitors by browser',
            data: browsers.slice(0, 2),
            nameKey: 'browser',
            valueKey: 'visitors',
            categories,
            donut: true,
            legend: true,
          },
        },
      },
      options,
    )
    const chart = new ChartHarness('root')

    assert.deepEqual(chart.sectorNames('visitors'), ['chrome', 'safari'])
    assert.deepEqual(
      chart.sectors('visitors').map(sector => sector.getAttribute('fill')),
      ['var(--color-chrome)', 'var(--color-safari)'],
    )
    assert.deepEqual(chart.legend?.labels, ['Chrome', 'Safari'])
    await a11yAudit()
  })

  test('RadarChart and RadialChart draw from plain data', async function (assert) {
    await renderSpec(
      {
        root: { type: 'Stack', props: {}, children: ['radar', 'radial'] },
        radar: {
          type: 'RadarChart',
          props: { title: 'Radar', data: visits, angleKey: 'month', series, legend: true },
        },
        radial: {
          type: 'RadialChart',
          props: {
            title: 'Radial',
            data: browsers,
            nameKey: 'browser',
            valueKey: 'visitors',
            categories,
          },
        },
      },
      options,
    )
    const radar = new PolarChartHarness('radar')
    const radial = new PolarChartHarness('radial')

    assert.strictEqual(radar.polygon('desktop').getAttribute('fill'), 'var(--color-desktop)')
    assert.deepEqual(radar.legend?.labels, ['Desktop', 'Mobile'])
    assert.deepEqual(
      radial.radialBars('visitors').map(bar => bar.getAttribute('fill')),
      ['var(--color-chrome)', 'var(--color-safari)', 'var(--muted-foreground)'],
      'a row with no category is grey, and the fill of a row is not used',
    )
    await a11yAudit()
  })

  test('a key that is not a plain name shows the fallback', async function (assert) {
    const scene = await renderSpec(
      {
        root: {
          type: 'BarChart',
          props: {
            title: 'Bad',
            data: visits,
            xKey: 'month',
            series: [{ key: 'a;} body{color:red', label: 'A', color: 'chart-1' }],
          },
        },
      },
      options,
    )

    assert.deepEqual(scene.harness.fallbacks, ['root'])
  })

  test('a key that is the name of an SVG attribute shows the fallback', async function (assert) {
    const scene = await renderSpec(
      {
        bar: {
          type: 'BarChart',
          props: {
            title: 'Bad',
            data: visits,
            xKey: 'month',
            series: [{ key: 'fill', label: 'A', color: 'chart-1' }],
          },
        },
        line: {
          type: 'LineChart',
          props: { title: 'Bad', data: visits, xKey: 'stroke', series },
        },
        root: { type: 'Stack', props: {}, children: ['bar', 'line'] },
      },
      options,
    )

    assert.deepEqual(scene.harness.fallbacks.sort(), ['bar', 'line'])
  })
})
