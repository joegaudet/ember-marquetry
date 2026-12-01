import { defineCatalog, type Spec, type SpecElement } from '@ember-marquetry/core'
import { z } from 'zod'

/** A small catalog for the tests. `Chart` has no component in the test registry. */
export const catalog = defineCatalog({
  components: {
    Text: {
      description: 'A line of text.',
      props: z.strictObject({ text: z.string(), size: z.number().optional() }),
    },
    Stack: {
      description: 'A vertical group.',
      props: z.strictObject({}),
      children: true,
    },
    Page: {
      description: 'A page with a header and a footer.',
      props: z.strictObject({ title: z.string() }),
      children: true,
      slots: ['header', 'footer'],
    },
    Button: {
      description: 'A button.',
      props: z.strictObject({ label: z.string() }),
      events: ['press'],
    },
    TextInput: {
      description: 'A text field.',
      props: z.strictObject({ label: z.string(), value: z.string().optional() }),
      events: ['change'],
    },
    Chart: {
      description: 'A chart.',
      props: z.strictObject({}),
    },
  },
  actions: {
    save: {
      description: 'Saves a name.',
      params: z.strictObject({ name: z.string() }),
    },
    ping: { description: 'Does nothing.' },
    remove: {
      description: 'Removes an item.',
      params: z.strictObject({ id: z.number() }),
      confirm: { title: 'Delete the item?', description: 'You cannot undo this.' },
    },
    archive: { description: 'Archives an item.', confirm: true },
  },
})

export type TestCatalog = typeof catalog

/** Makes a spec. */
export function makeSpec(
  root: string | null,
  elements: Record<string, SpecElement>,
  state: Record<string, unknown> = {},
): Spec {
  return { root, elements, state }
}
