import type { ComponentDefinition, StandardSchema } from '@ember-marquetry/core'
import type { MarquetryComponentSignature } from '@ember-marquetry/ember'

/** The component definitions of one group of the catalog. */
export type Definitions = Record<string, ComponentDefinition>

/** The signature of the registry component for the definition `Name` of a group. */
export type SignatureOf<D extends Definitions, Name extends keyof D> = MarquetryComponentSignature<
  D[Name]['props'] extends StandardSchema<infer Output> ? Output : never
>
