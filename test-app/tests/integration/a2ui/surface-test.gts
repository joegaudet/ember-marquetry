import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import {
  ButtonHarness,
  CheckboxHarness,
  DialogHarness,
  InputHarness,
  RadioGroupHarness,
  SliderHarness,
  TabsHarness,
  TextareaHarness,
  ToggleGroupHarness,
} from '@ember-joinery/test-support'
import { A2UI_EVENT, A2UI_OPEN_URL, convertA2ui, toA2uiAction } from '@ember-marquetry/a2ui'
import type { ActionHandler } from '@ember-marquetry/ember'
import { a2uiCatalog, a2uiEventHandler, a2uiRegistry } from '@ember-marquetry/joinery/a2ui'
import { RenderHarness } from '@ember-marquetry/test-support'
import { renderSpec } from '../../helpers/joinery.gts'

const V = 'v0.9.1'
const NOW = new Date('2026-12-01T10:00:00.000Z')

/** Converts A2UI components and a data model, and renders the surface `s`. */
async function renderSurface(
  components: Record<string, unknown>[],
  data: Record<string, unknown> = {},
  actions: Record<string, ActionHandler> = {},
) {
  const { specs, issues } = convertA2ui([
    { version: V, createSurface: { surfaceId: 's', catalogId: 'basic' } },
    { version: V, updateComponents: { surfaceId: 's', components } },
    { version: V, updateDataModel: { surfaceId: 's', value: data } },
  ])
  const spec = specs['s']!
  const scene = await renderSpec(spec.elements, {
    state: spec.state,
    catalog: a2uiCatalog,
    registry: a2uiRegistry,
    actions,
  })
  return { scene, issues, validation: a2uiCatalog.validate(spec) }
}

module('Integration | a2ui | basic catalog', function (hooks) {
  setupRenderingTest(hooks)

  test('a form binds its fields, and the button sends the a2ui.event action', async function (assert) {
    const sent: unknown[] = []
    const { scene, issues, validation } = await renderSurface(
      [
        { id: 'root', component: 'Column', children: ['title', 'name', 'subscribe', 'submit'] },
        { id: 'title', component: 'Text', text: 'Contact us', variant: 'h1' },
        { id: 'name', component: 'TextField', label: 'Name', value: { path: '/contact/name' } },
        {
          id: 'subscribe',
          component: 'CheckBox',
          label: 'Subscribe',
          value: { path: '/contact/subscribe' },
        },
        { id: 'submit_label', component: 'Text', text: 'Send' },
        {
          id: 'submit',
          component: 'Button',
          child: 'submit_label',
          variant: 'primary',
          action: {
            event: {
              name: 'submitContactForm',
              context: {
                formId: 'contact',
                name: { path: '/contact/name' },
                subscribe: { path: '/contact/subscribe' },
              },
            },
          },
        },
      ],
      { contact: { name: 'Ada', subscribe: false } },
      {
        [A2UI_EVENT]: a2uiEventHandler(
          message => sent.push(message),
          () => NOW,
        ),
      },
    )
    assert.deepEqual(issues, [])
    assert.deepEqual(validation, [])

    const name = new InputHarness('name')
    assert.strictEqual(name.label, 'Name')
    assert.strictEqual(name.value, 'Ada')
    await name.fillIn('Grace')
    await new CheckboxHarness('subscribe').check()
    assert.deepEqual(scene.state['contact'], { name: 'Grace', subscribe: true })

    const button = new ButtonHarness('submit')
    assert.strictEqual(button.text, 'Send')
    await button.click()
    // The handler sends the client message that toA2uiAction makes.
    assert.deepEqual(sent, [
      toA2uiAction(
        {
          name: 'submitContactForm',
          surfaceId: 's',
          sourceComponentId: 'submit',
          context: { formId: 'contact', name: 'Grace', subscribe: true },
        },
        NOW,
      ),
    ])
    assert.deepEqual(sent, [
      {
        version: 'v0.9.1',
        action: {
          name: 'submitContactForm',
          surfaceId: 's',
          sourceComponentId: 'submit',
          timestamp: '2026-12-01T10:00:00.000Z',
          context: { formId: 'contact', name: 'Grace', subscribe: true },
        },
      },
    ])
    assert.deepEqual(scene.errors, [])
    await a11yAudit()
  })

  test('a borderless button opens a URL with the a2ui.openUrl action', async function (assert) {
    const urls: unknown[] = []
    const { scene } = await renderSurface(
      [
        {
          id: 'root',
          component: 'Button',
          child: 'label',
          variant: 'borderless',
          action: { functionCall: { call: 'openUrl', args: { url: { path: '/url' } } } },
        },
        { id: 'label', component: 'Text', text: 'Read the docs' },
      ],
      { url: 'https://a2ui.org' },
      { [A2UI_OPEN_URL]: params => void urls.push(params['url']) },
    )

    await new ButtonHarness('root').click()
    assert.deepEqual(urls, ['https://a2ui.org'])
    assert.deepEqual(scene.errors, [])
    await a11yAudit()
  })

  test('tabs show the child of the selected tab only', async function (assert) {
    await renderSurface(
      [
        {
          id: 'root',
          component: 'Tabs',
          tabs: [
            { title: 'People', child: 'people' },
            { title: { path: '/second' }, child: 'notes' },
          ],
          accessibility: { label: 'Sections' },
        },
        { id: 'people', component: 'List', children: { componentId: 'person', path: '/people' } },
        { id: 'person', component: 'Text', text: { path: 'name' } },
        { id: 'notes', component: 'TextField', label: 'Notes', variant: 'longText' },
      ],
      { second: 'Notes', people: [{ name: 'Grace' }, { name: 'Alan' }] },
    )
    const tabs = new TabsHarness('root')

    assert.strictEqual(tabs.listLabel, 'Sections')
    assert.deepEqual(
      tabs.triggers.map(trigger => trigger.textContent?.trim()),
      ['People', 'Notes'],
    )
    assert.strictEqual(tabs.panelText, 'Grace Alan')
    await tabs.select('1')
    assert.strictEqual(new TextareaHarness('notes').label, 'Notes')
    await new RenderHarness().textOf(tabs.panel!).should.not.include('Grace')
    await a11yAudit()
  })

  test('a modal opens from its trigger and shows its content', async function (assert) {
    const { scene } = await renderSurface([
      {
        id: 'root',
        component: 'Modal',
        trigger: 'open',
        content: 'body',
        accessibility: { label: 'Details' },
      },
      { id: 'open_label', component: 'Text', text: 'Show details' },
      { id: 'open', component: 'Button', child: 'open_label', action: { event: { name: 'open' } } },
      { id: 'body', component: 'Card', child: 'text' },
      { id: 'text', component: 'Text', text: 'More about the surface.' },
    ])
    const dialog = new DialogHarness('root')

    assert.false(dialog.isOpen)
    await new ButtonHarness('open').click()
    assert.true(dialog.isOpen)
    assert.strictEqual(dialog.label, 'Details')
    await scene.harness.textOf(dialog.content!).should.include('More about the surface.')
    // The button also sends its event. This app has no handler, so it reports that.
    assert.deepEqual(
      scene.errors.map(error => error.code),
      ['missing-handler'],
    )
    await a11yAudit()
  })

  test('a choice picker writes a list of values', async function (assert) {
    const { scene } = await renderSurface(
      [
        { id: 'root', component: 'Column', children: ['contact', 'topics'] },
        {
          id: 'contact',
          component: 'ChoicePicker',
          label: 'Contact by',
          options: [
            { label: 'Email', value: 'email' },
            { label: 'Phone', value: 'phone' },
          ],
          value: { path: '/contact' },
        },
        {
          id: 'topics',
          component: 'ChoicePicker',
          label: 'Topics',
          variant: 'multipleSelection',
          displayStyle: 'chips',
          options: [
            { label: 'News', value: 'news' },
            { label: 'Sport', value: 'sport' },
          ],
          value: { path: '/topics' },
        },
      ],
      { contact: ['email'], topics: ['news'] },
    )
    const contact = new RadioGroupHarness('contact')
    const topics = new ToggleGroupHarness('topics')

    assert.strictEqual(contact.value, 'email')
    await contact.choose('phone')
    assert.deepEqual(scene.state['contact'], ['phone'])

    assert.deepEqual(topics.value, ['news'])
    await topics.toggle('sport')
    assert.deepEqual(scene.state['topics'], ['news', 'sport'])
    await a11yAudit()
  })

  test('a slider, a date and time field, and the media show their values', async function (assert) {
    const { scene, validation } = await renderSurface(
      [
        {
          id: 'root',
          component: 'Column',
          children: ['heading', 'volume', 'start', 'icon', 'image', 'video', 'audio', 'line'],
        },
        { id: 'heading', component: 'Text', text: 'Settings', variant: 'h2' },
        { id: 'volume', component: 'Slider', label: 'Volume', max: 1, value: { path: '/v' } },
        {
          id: 'start',
          component: 'DateTimeInput',
          label: 'Start',
          enableDate: true,
          enableTime: true,
          value: { path: '/start' },
        },
        { id: 'icon', component: 'Icon', name: 'mail', accessibility: { label: 'Mail' } },
        {
          id: 'image',
          component: 'Image',
          url: '/hero.png',
          description: 'A mountain',
          variant: 'avatar',
        },
        { id: 'video', component: 'Video', url: '/clip.mp4', accessibility: { label: 'A clip' } },
        { id: 'audio', component: 'AudioPlayer', url: '/intro.mp3', description: 'The intro' },
        { id: 'line', component: 'Divider' },
      ],
      { v: 0.5, start: '2026-06-01T09:30:00Z' },
    )
    assert.deepEqual(validation, [])

    assert.deepEqual(new SliderHarness('volume').value, [0.5])
    const start = new InputHarness('start')
    assert.strictEqual(start.type, 'datetime-local')
    assert.strictEqual(start.value, '2026-06-01T09:30')
    await start.fillIn('2026-07-04T18:00')
    assert.strictEqual(scene.state['start'], '2026-07-04T18:00')
    // The input of the browser has no time zone, so the component reports the zone of the value.
    assert.deepEqual(
      scene.errors.map(error => [error.code, error.elementId]),
      [['component-error', 'start']],
    )

    const { harness } = scene
    await harness.attributeOf(harness.find('heading'), 'role').should.equal('heading')
    await harness.attributeOf(harness.find('heading'), 'aria-level').should.equal('2')
    assert.strictEqual(harness.find('icon').localName, 'svg')
    await harness.attributeOf(harness.find('icon'), 'aria-label').should.equal('Mail')
    await harness.attributeOf(harness.find('image'), 'alt').should.equal('A mountain')
    await new RenderHarness({ within: harness.find('video') })
      .attributeOf('video', 'src')
      .should.equal('/clip.mp4')
    await harness.text('audio').should.include('The intro')
    assert.deepEqual(harness.fallbacks, [])
    await a11yAudit()
  })
})
