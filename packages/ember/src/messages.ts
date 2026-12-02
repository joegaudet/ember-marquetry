/** A built-in string, as data for a translation catalog. */
export interface Message {
  /** A stable key: `marquetry.<part>.<name>`. */
  id: string
  /** The English text. */
  message: string
  /** A note for translators. */
  description?: string
}

/**
 * Each string that `@ember-marquetry/ember` shows by itself, in English. An argument of
 * `<Render>` (`@fallbackLabel`, `@confirmLabel` and the others) replaces each one.
 */
export const messages = {
  fallbackLabel: {
    id: 'marquetry.fallback.label',
    message: 'This part cannot be shown.',
    description: 'Shows in the place of an element that is not valid.',
  },
  skeletonLabel: {
    id: 'marquetry.skeleton.label',
    message: 'Loading',
    description: 'Shows in the place of an element that did not arrive yet.',
  },
  confirmTitle: {
    id: 'marquetry.confirm.title',
    message: 'Are you sure?',
    description: 'The title of the confirm dialog, when the action has no title.',
  },
  confirmLabel: { id: 'marquetry.confirm.confirm', message: 'Confirm' },
  cancelLabel: { id: 'marquetry.confirm.cancel', message: 'Cancel' },
} satisfies Record<string, Message>
