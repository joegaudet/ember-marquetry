import { getOwner } from '@ember/owner'
import type { Message } from './messages.ts'

/**
 * Translates the built-in strings. An app registers one as `translator:main`, the same
 * registration that Joinery uses:
 *
 *   owner.register('translator:main', translator, { instantiate: false })
 */
export interface Translator {
  /** A BCP 47 locale. Make it tracked, so that a change of locale renders again. */
  readonly locale: string
  /** The translated string. */
  t(message: Message, values?: Record<string, unknown>): string
}

/** A built-in string from the translator of the app, or in English when the app has none. */
export function translate(context: object, message: Message): string {
  const translator = getOwner(context)?.lookup('translator:main') as Translator | undefined
  return translator?.t(message) ?? message.message
}
