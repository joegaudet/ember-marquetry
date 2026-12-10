import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import {
  DashboardPageHarness,
  DetailPageHarness,
  WizardPageHarness,
} from '@ember-marquetry/joinery/test-support'
import { z } from 'zod'
import { defineCatalog, mergeCatalogs } from '@ember-marquetry/core'
import { catalog } from '@ember-marquetry/joinery'
import { the } from '@ember-marquetry/test-support'
import { renderSpec } from '../../helpers/joinery.gts'

const withSubmit = mergeCatalogs(
  catalog,
  defineCatalog({
    components: {},
    actions: { submit: { description: 'Sends the order.', params: z.strictObject({}) } },
  }),
)

const text = (value: string) => ({ type: 'Text', props: { text: value } })

module('Integration | joinery | page templates', function (hooks) {
  setupRenderingTest(hooks)

  test('DashboardPage puts each slot in its place', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'DashboardPage',
        props: { title: 'Sales', description: 'This month' },
        children: ['body'],
        slots: { actions: ['act'], metrics: ['m1', 'm2'], aside: ['side'] },
      },
      body: text('Body'),
      act: text('Action'),
      m1: text('Metric 1'),
      m2: text('Metric 2'),
      side: text('Side'),
    })
    const page = new DashboardPageHarness('root')

    assert.strictEqual(page.title, 'Sales')
    assert.strictEqual(page.description, 'This month')
    assert.strictEqual(page.headingLevel, 1)
    assert.true(page.actions?.contains(scene.harness.find('act')))
    assert.true(page.metrics?.contains(scene.harness.find('m2')))
    assert.true(page.main.contains(scene.harness.find('body')))
    assert.true(page.aside?.contains(scene.harness.find('side')))
    const main = page.main.getBoundingClientRect()
    const aside = page.aside!.getBoundingClientRect()
    assert.true(main.right <= aside.left, 'the aside is at the side in a wide window')
    await a11yAudit()
  })

  test('DashboardPage has no element for an empty slot', async function (assert) {
    await renderSpec({
      root: { type: 'DashboardPage', props: { title: 'Sales', headingLevel: 2 }, children: [] },
    })
    const page = new DashboardPageHarness('root')

    assert.strictEqual(page.description, null)
    assert.strictEqual(page.headingLevel, 2)
    assert.strictEqual(page.actions, null)
    assert.strictEqual(page.metrics, null)
    assert.strictEqual(page.aside, null)
    await a11yAudit()
  })

  test('a slot that the template does not have is not valid', async function (assert) {
    const scene = await renderSpec({
      root: { type: 'DashboardPage', props: { title: 'Sales' }, slots: { sidebar: ['a'] } },
      a: text('A'),
    })

    assert.strictEqual(scene.spec.elements['root']?.type, 'DashboardPage')
    assert.false(scene.harness.has('a'), 'the content of the unknown slot has no place')
  })

  test('DetailPage puts each slot in its place', async function (assert) {
    const scene = await renderSpec({
      root: {
        type: 'DetailPage',
        props: { title: 'Order 12', description: 'Paid' },
        children: ['body'],
        slots: { breadcrumb: ['crumb'], actions: ['act'], aside: ['facts'] },
      },
      body: text('Body'),
      crumb: text('Orders'),
      act: text('Action'),
      facts: text('Facts'),
    })
    const page = new DetailPageHarness('root')

    assert.strictEqual(page.title, 'Order 12')
    assert.strictEqual(page.description, 'Paid')
    assert.true(page.breadcrumb?.contains(scene.harness.find('crumb')))
    assert.true(page.actions?.contains(scene.harness.find('act')))
    assert.true(page.main.contains(scene.harness.find('body')))
    assert.true(page.aside?.contains(scene.harness.find('facts')))
    assert.true(
      page.breadcrumb!.getBoundingClientRect().bottom <=
        page.titleElement.getBoundingClientRect().top,
      'the breadcrumb is above the title',
    )
    await a11yAudit()
  })

  const wizard = {
    root: {
      type: 'WizardPage',
      props: { title: 'New order' },
      children: ['one', 'two', 'three'],
      on: {
        stepChange: { action: 'state.set', params: { path: '/moved', value: true } },
        finish: { action: 'submit' },
      },
    },
    one: { type: 'WizardStep', props: { label: 'Customer' }, children: ['a'] },
    two: { type: 'WizardStep', props: { label: 'Items' }, children: ['b'] },
    three: { type: 'WizardStep', props: { label: 'Review' }, children: ['c'] },
    a: text('Step one'),
    b: text('Step two'),
    c: text('Step three'),
  }

  test('WizardPage shows one step and moves with its buttons', async function (assert) {
    const scene = await renderSpec(wizard, {
      catalog: withSubmit,
      actions: { submit: () => 'sent' },
    })
    const page = new WizardPageHarness('root')

    assert.deepEqual(page.steps, ['Customer', 'Items', 'Review'])
    assert.strictEqual(page.currentStep, 'Customer')
    await page.textOf(page.main).should.equal('Step one')
    await the(page.backButton.disabled).should.be.true()
    await page.textOf(page.backButton).should.equal('Back')
    assert.false(page.isLastStep)
    await a11yAudit()

    await page.next()
    assert.strictEqual(page.currentStep, 'Items')
    await page.textOf(page.main).should.equal('Step two')
    assert.true(scene.harness.has('two'))
    assert.false(scene.harness.has('one'))
    assert.deepEqual(scene.state, { moved: true }, 'stepChange starts its action')

    await page.next()
    assert.true(page.isLastStep)
    await page.textOf(page.finishButton).should.equal('Finish')
    await page.back()
    assert.strictEqual(page.currentStep, 'Items')
    await page.next()
    await page.finish()
    assert.deepEqual(scene.actionNames.at(-1), 'submit')
    await a11yAudit()
  })

  test('WizardPage binds its step to the state', async function (assert) {
    const scene = await renderSpec(
      {
        ...wizard,
        root: { ...wizard.root, props: { title: 'New order', step: { $bind: '/step' } } },
      },
      { state: { step: 1 } },
    )
    const page = new WizardPageHarness('root')

    assert.strictEqual(page.currentStep, 'Items')
    await page.next()
    assert.strictEqual(scene.state['step'], 2)
    assert.strictEqual(page.currentStep, 'Review')
    await a11yAudit()
  })

  test('WizardPage translates its strings', async function () {
    this.owner.register(
      'translator:main',
      { locale: 'fr', t: (message: { id: string }) => `[${message.id}]` },
      { instantiate: false },
    )
    await renderSpec(wizard)
    const page = new WizardPageHarness('root')

    await page.textOf(page.backButton).should.equal('[marquetry.wizard.back]')
    await page.textOf(page.nextButton).should.equal('[marquetry.wizard.next]')
    await page
      .attributeOf('[data-mq-part="steps"]', 'aria-label')
      .should.equal('[marquetry.wizard.steps]')
  })
})
