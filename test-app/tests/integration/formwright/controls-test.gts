import { module, test } from 'qunit'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { SpecElement } from '@ember-marquetry/core'
import { CurrencyHarness, FieldHarness, FormHarness } from '@ember-formwright/test-support'
import { joineryControls } from '@ember-joinery/formwright'
import {
  CheckboxFieldHarness,
  CheckboxGroupFieldHarness,
  ComboboxFieldHarness,
  DatePickerFieldHarness,
  InputFieldHarness,
  InputOTPFieldHarness,
  NativeSelectFieldHarness,
  NumberFieldHarness,
  RadioGroupFieldHarness,
  RatingFieldHarness,
  SelectFieldHarness,
  SliderFieldHarness,
  SwitchFieldHarness,
  ToggleFieldHarness,
  ToggleGroupFieldHarness,
} from '@ember-joinery/formwright/test-support'
import { CONTROL_NAMES } from '@ember-marquetry/formwright'
import { renderForm } from './scene.ts'

const choices = (...values: string[]) =>
  values.map(value => ({ value, label: value.toUpperCase() }))

/** One field for each control component of the bridge: path, control and more props. */
const FIELDS: [string, string, Record<string, unknown>?][] = [
  ['name', 'input'],
  ['age', 'number'],
  ['bio', 'textarea'],
  ['budget', 'currency'],
  ['plan', 'select', { options: choices('free', 'team') }],
  ['country', 'native-select', { options: choices('pt', 'ca') }],
  ['city', 'combobox', { options: choices('lisbon', 'porto') }],
  ['terms', 'checkbox'],
  ['topics', 'checkbox-group', { options: choices('news', 'tips') }],
  ['size', 'radio', { options: choices('s', 'm') }],
  ['notify', 'switch'],
  ['bold', 'toggle'],
  ['align', 'toggle-group', { options: choices('left', 'right') }],
  ['volume', 'slider'],
  ['stars', 'rating'],
  ['code', 'input-otp'],
  ['day', 'date-picker'],
]

function spec(): Record<string, SpecElement> {
  const elements: Record<string, SpecElement> = {
    root: {
      type: 'Form',
      props: { name: 'all', submitLabel: 'Save', layout: 'horizontal', model: { $bind: '/all' } },
      children: FIELDS.map(([path]) => path),
    },
  }
  for (const [path, control, props] of FIELDS) {
    elements[path] = {
      type: 'Field',
      props: { for: path, label: `The ${path}`, control, ...props },
    }
  }
  return elements
}

const model = {
  name: '',
  age: null,
  bio: '',
  budget: null,
  plan: null,
  country: null,
  city: null,
  terms: false,
  topics: [],
  size: null,
  notify: false,
  bold: false,
  align: null,
  volume: 50,
  stars: null,
  code: '',
  day: null,
}

module('Integration | formwright | controls', function (hooks) {
  setupRenderingTest(hooks)

  test('the catalog lists each control that the bridge registers', function (assert) {
    assert.deepEqual([...CONTROL_NAMES].sort(), Object.keys(joineryControls).sort())
  })

  test('a field renders each kind of control of the bridge, and a submit writes its value', async function (assert) {
    const scene = await renderForm(spec(), { state: { all: model } })
    const form = new FormHarness('all')

    assert.deepEqual(scene.harness.fallbacks, [])
    assert.deepEqual(
      FIELDS.map(([path]) => form.field(path, FieldHarness).type),
      FIELDS.map(([, control]) => control),
    )
    await a11yAudit()

    await form.field('name', InputFieldHarness).fillIn('Ada')
    await form.field('age', NumberFieldHarness).fillIn('36')
    await form.field('bio', InputFieldHarness).fillIn('A mathematician')
    await form.field('budget', CurrencyHarness).fillIn('12')
    await form.field('plan', SelectFieldHarness).select('team')
    await form.field('country', NativeSelectFieldHarness).select('ca')
    await form.field('city', ComboboxFieldHarness).select('PORTO')
    await form.field('terms', CheckboxFieldHarness).check()
    await form.field('topics', CheckboxGroupFieldHarness).select(['news', 'tips'])
    await form.field('size', RadioGroupFieldHarness).select('m')
    await form.field('notify', SwitchFieldHarness).check()
    await form.field('bold', ToggleFieldHarness).toggle()
    await form.field('align', ToggleGroupFieldHarness).toggle('right')
    await form.field('volume', SliderFieldHarness).press('ArrowRight')
    await form.field('stars', RatingFieldHarness).select(4)
    await form.field('code', InputOTPFieldHarness).fillIn('123456')
    await form.field('day', DatePickerFieldHarness).pick('2026-11-10')
    await form.submit()

    const { day, ...saved } = scene.state['all'] as Record<string, unknown>
    assert.deepEqual(saved, {
      name: 'Ada',
      age: 36,
      bio: 'A mathematician',
      budget: 12,
      plan: 'team',
      country: 'ca',
      city: 'porto',
      terms: true,
      topics: ['news', 'tips'],
      size: 'm',
      notify: true,
      bold: true,
      align: 'right',
      volume: 51,
      stars: 4,
      code: '123456',
    })
    assert.true(day instanceof Date, 'the date picker stores a Date')
    assert.strictEqual((day as Date).getDate(), 10)
    await a11yAudit()
  })
})
