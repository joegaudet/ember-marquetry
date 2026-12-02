import type { TOC } from '@ember/component/template-only'
import type { ModifierLike } from '@glint/template'
import { modifier } from 'ember-modifier'
import { ContextKey, Provide } from '../context.gts'

/** A Joinery part modifier that makes an element the trigger of an overlay. */
export type TriggerModifier = ModifierLike<{ Element: HTMLElement }>

/** The trigger modifier of the nearest overlay. The catalog `Button` applies it to itself. */
export const TRIGGER = new ContextKey<TriggerModifier>('trigger')

/** The modifier for a `Button` that is not in a trigger slot. */
export const noTrigger: TriggerModifier = modifier(() => {})

interface TriggerSlotSignature {
  Args: { trigger: TriggerModifier }
  Blocks: { default: [] }
}

/**
 * Wraps the `trigger` slot of an overlay. A catalog `Button` in the slot becomes the trigger of
 * the overlay, with the ARIA attributes and the focus rules of Joinery. The `span` has no box.
 * It limits the context to the slot.
 */
export const TriggerSlot: TOC<TriggerSlotSignature> = <template>
  <span class="mq-trigger" data-mq-part="trigger">
    <Provide @key={{TRIGGER}} @value={{@trigger}}>{{yield}}</Provide>
  </span>
</template>
