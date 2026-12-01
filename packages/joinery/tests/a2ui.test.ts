import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { A2UI_EVENT, A2UI_OPEN_URL, convertA2ui } from '@ember-marquetry/a2ui'
import { defineCatalog } from '@ember-marquetry/core'
import { describe, expect, it } from 'vitest'
import { a2uiActions, a2uiDefinitions, BASIC_CATALOG } from '../src/add-ons/a2ui/catalog.ts'
import { catalogContext } from '../src/options.ts'

const context = catalogContext()
const catalog = defineCatalog({
  components: a2uiDefinitions(context),
  actions: a2uiActions(context),
})

// profile-card and contact-form are the examples of the A2UI v0.9.1 specification, as they are.
// gallery has each component that the examples do not have.
const fixture = (name: string) =>
  convertA2ui(readFileSync(join(import.meta.dirname, 'fixtures/a2ui', `${name}.jsonl`), 'utf8'))

const component = (props: Record<string, unknown>) =>
  convertA2ui([
    { version: 'v0.9.1', createSurface: { surfaceId: 's', catalogId: 'basic' } },
    {
      version: 'v0.9.1',
      updateComponents: { surfaceId: 's', components: [{ id: 'root', ...props }] },
    },
  ]).specs.s!

describe('the A2UI basic catalog', () => {
  it('has a definition for each component of the basic catalog, and the two actions', () => {
    expect(Object.keys(catalog.components).sort()).toEqual([...BASIC_CATALOG].sort())
    expect(Object.keys(catalog.actions).sort()).toEqual([A2UI_EVENT, A2UI_OPEN_URL].sort())
  })

  it('validates the profile card of the specification with no errors', () => {
    const { specs, issues } = fixture('profile-card')
    // The surface options are for the app; the converter reports that it does not apply them.
    expect(issues).toEqual([
      'createSurface: "theme" is not applied',
      'createSurface: "sendDataModel" is not applied',
    ])
    expect(catalog.validate(specs.user_profile_card!)).toEqual([])
  })

  it('validates the contact form of the specification with no errors', () => {
    const { specs, issues } = fixture('contact-form')
    // The converter reports what it does not convert. The catalog accepts the rest.
    expect(issues).toEqual([
      'email_field: checks are not supported',
      'phone_field: checks are not supported',
      'submit_button.action.context.clientTime: the function "formatDate" is not supported',
    ])
    expect(catalog.validate(specs.contact_form_1!)).toEqual([])
  })

  it('validates a surface with each component and each kind of value with no errors', () => {
    const { specs, issues } = fixture('gallery')
    expect(issues).toEqual([])
    const spec = specs.gallery!
    const types = new Set(Object.values(spec.elements).map(element => element.type))
    expect([...types].sort()).toEqual([...BASIC_CATALOG].sort())
    // The gallery loads its image and video from example.com. A media URL of another host must
    // be in `urls.mediaHosts`.
    const media = catalogContext({ urls: { mediaHosts: ['example.com'] } })
    const withMedia = defineCatalog({
      components: a2uiDefinitions(media),
      actions: a2uiActions(media),
    })
    expect(withMedia.validate(spec)).toEqual([])
    expect(catalog.validate(spec).map(issue => issue.elementId)).toEqual(['hero', 'video'])
  })

  it('validates the params of the two actions', () => {
    const event = { name: 'go', surfaceId: 's', sourceComponentId: 'b', context: { n: 1 } }
    expect(catalog.validateAction(A2UI_EVENT, event).ok).toBe(true)
    expect(catalog.validateAction(A2UI_EVENT, { name: 'go' }).ok).toBe(false)
    expect(catalog.validateAction(A2UI_OPEN_URL, { url: 'https://a2ui.org' }).ok).toBe(true)
    expect(catalog.validateAction(A2UI_OPEN_URL, { url: 'javascript:alert(1)' }).ok).toBe(false)
  })

  // The renderer repairs props and removes an unknown prop, so `validate` is where it shows.
  it.each([
    ['a validationRegexp', { component: 'TextField', label: 'x', validationRegexp: '^a$' }],
    [
      'a filterable ChoicePicker',
      { component: 'ChoicePicker', options: [], value: [], filterable: true },
    ],
    ['an icon from an SVG path', { component: 'Icon', name: { svgPath: 'M0 0L10 10' } }],
    ['an icon name that is not in the list', { component: 'Icon', name: 'rocket' }],
    [
      'an accessibility label on Text',
      { component: 'Text', text: 'x', accessibility: { label: 'y' } },
    ],
    [
      'a media URL with a scheme that is not permitted',
      { component: 'Image', url: 'file:///etc/passwd' },
    ],
    ['a Slider with no label', { component: 'Slider', max: 10, value: 1 }],
  ])('reports %s as a validation error', (_name, props) => {
    const issues = catalog.validate(component(props))
    expect(issues.map(issue => issue.code)).toEqual(['invalid-props'])
  })
})
