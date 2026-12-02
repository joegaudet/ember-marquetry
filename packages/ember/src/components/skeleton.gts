import type { TOC } from '@ember/component/template-only'

export interface SkeletonSignature {
  Element: Element
  Args: {
    /** The id of the spec element that did not arrive yet. Empty when the spec has no root yet. */
    id: string
    /** The text for the user. */
    label: string
  }
}

/** Shows in the place of an element that did not arrive yet, while the stream is open. */
export const Skeleton: TOC<SkeletonSignature> = <template>
  <span role="status" aria-busy="true" ...attributes>{{@label}}</span>
</template>
