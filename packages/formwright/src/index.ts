import { registerJoineryControls, registerJoineryLayouts } from '@ember-joinery/formwright'
import { defineRegistry } from '@ember-marquetry/ember'
import { formwrightCatalog } from './catalog.ts'
import { FormField, Fieldset } from './components/field.gts'
import { Form } from './components/form.gts'

/** A Glimmer component for each component of the form catalog, with or without validators. */
export const formwrightRegistry = defineRegistry(formwrightCatalog, {
  Form,
  Field: FormField,
  Fieldset,
})

/**
 * Registers Joinery's controls and field layouts with Formwright. Call it once, at boot, for
 * example in `app/app.ts`. It does not change the default layout of the other forms of the app.
 * An app that calls `setupJoineryForms()` of `@ember-joinery/formwright` does not need it.
 */
export function setupMarquetryForms(): void {
  registerJoineryControls()
  registerJoineryLayouts()
}

export {
  CONTROL_NAMES,
  createFormwrightCatalog,
  formwrightCatalog,
  type ControlName,
  type FormwrightCatalog,
  type FormwrightCatalogOptions,
  type FormProps,
} from './catalog.ts'
export { FormField, Fieldset } from './components/field.gts'
export { Form, type FormContext, type FormParts } from './components/form.gts'
export { combineValidators, rulesSchema, type FieldRules, type RuledField } from './validation.ts'
