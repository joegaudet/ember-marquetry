import { defineCatalog } from '@ember-marquetry/core'
import { z } from 'zod'

/**
 * A small catalog for this example. An app uses the catalog from `@ember-marquetry/joinery`,
 * and the server and the client must use the same one.
 */
export const catalog = defineCatalog({
  components: {
    Stack: {
      description: 'Children in a column, or in a row.',
      props: z.strictObject({
        direction: z.enum(['column', 'row']).optional(),
        gap: z.number().int().min(0).max(12).optional(),
      }),
      children: true,
    },
    Heading: {
      description: 'A heading.',
      props: z.strictObject({ text: z.string(), level: z.number().int().min(1).max(4).optional() }),
    },
    Text: {
      description: 'A paragraph of text.',
      props: z.strictObject({ text: z.string() }),
    },
    Button: {
      description: 'A button. Its "press" event starts an action.',
      props: z.strictObject({ label: z.string() }),
      events: ['press'],
    },
  },
})
