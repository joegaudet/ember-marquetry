import type { TOC } from '@ember/component/template-only'
import type { MarquetryError } from '../errors.ts'

export interface FallbackSignature {
  Element: Element
  Args: {
    /** The id of the spec element that cannot render. */
    id: string
    /** Why the element cannot render. */
    error: MarquetryError
    /** The text for the user. */
    label: string
  }
}

/**
 * Shows in the place of an element that cannot render. It is static text with the `note` role.
 * It is not a live region: a spec can have many of them, and each one would make an announcement.
 */
export const Fallback: TOC<FallbackSignature> = <template>
  <span role="note" data-mq-error={{@error.code}} ...attributes>{{@label}}</span>
</template>
