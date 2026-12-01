import type { ComponentLike } from '@glint/template'
import type { Catalog, Spec } from '@ember-marquetry/core'
import type { FallbackSignature } from './components/fallback.gts'
import type { SkeletonSignature } from './components/skeleton.gts'
import type { MarquetryError } from './errors.ts'
import type { Registry } from './registry.ts'

/** The item of the nearest `repeat`. */
export interface RepeatScope {
  item: unknown
  index: number
  itemPath: string
}

/** The part of a catalog that the renderer uses. */
export type RenderCatalog = Pick<
  Catalog,
  'components' | 'actions' | 'validateProps' | 'repairProps' | 'validateAction'
>

/** What `<Render>` gives to each element that it renders. */
export interface RenderContext {
  readonly spec: Spec
  readonly catalog: RenderCatalog
  readonly registry: Registry
  readonly state: Record<string, unknown>
  readonly streaming: boolean
  readonly Fallback: ComponentLike<FallbackSignature>
  readonly Skeleton: ComponentLike<SkeletonSignature>
  readonly fallbackLabel: string
  readonly skeletonLabel: string
  /** Reports an error from a render: one time for each element and cause. */
  report(error: MarquetryError): void
  /** Starts the actions of an event of an element. */
  emit(id: string, event: string, detail: unknown, repeat: RepeatScope | undefined): Promise<void>
  /** Writes a value at a state pointer. */
  write(id: string, path: string, value: unknown): void
}
