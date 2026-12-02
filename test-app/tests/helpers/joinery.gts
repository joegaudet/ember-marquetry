import { render } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import type { Catalog, PatchOp, Spec, SpecElement } from '@ember-marquetry/core'
import {
  Render,
  type ActionEvent,
  type ActionHandler,
  type MarquetryError,
  type Registry,
  type RenderCatalog,
} from '@ember-marquetry/ember'
import {
  catalog as joineryCatalog,
  Confirm,
  registry as joineryRegistry,
} from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'

export interface SceneOptions {
  /** The id of the root element. Default: `root`. */
  root?: string
  state?: Record<string, unknown>
  actions?: Record<string, ActionHandler>
  catalog?: RenderCatalog | Catalog
  registry?: Registry
}

/** What a test reads after `renderSpec`: the state, the action events and the errors. */
export class Scene {
  @tracked spec: Spec
  /** The state after the last change. */
  state: Record<string, unknown>
  /** Each action that ran, in order. */
  events: ActionEvent[] = []
  errors: MarquetryError[] = []
  patches: PatchOp[] = []
  readonly harness = new RenderHarness()

  constructor(spec: Spec) {
    this.spec = spec
    this.state = spec.state
  }

  onStateChange = (state: Record<string, unknown>, patches: PatchOp[]) => {
    this.state = state
    this.patches.push(...patches)
  }
  onAction = (event: ActionEvent) => void this.events.push(event)
  onError = (error: MarquetryError) => void this.errors.push(error)

  /** The names of the actions that ran, in order. */
  get actionNames(): string[] {
    return this.events.map(event => event.action)
  }
}

/**
 * Renders spec elements through `<Render>` with the Joinery catalog and registry. The tests of
 * each catalog component use it.
 *
 *   const scene = await renderSpec({ root: { type: 'Button', props: { label: 'Save' } } })
 */
export async function renderSpec(
  elements: Record<string, SpecElement>,
  options: SceneOptions = {},
): Promise<Scene> {
  const scene = new Scene({ root: options.root ?? 'root', elements, state: options.state ?? {} })
  const catalog = (options.catalog ?? joineryCatalog) as RenderCatalog
  const registry = options.registry ?? joineryRegistry
  const actions = options.actions ?? {}
  await render(
    <template>
      <Render
        @spec={{scene.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @actions={{actions}}
        @Confirm={{Confirm}}
        @onStateChange={{scene.onStateChange}}
        @onAction={{scene.onAction}}
        @onError={{scene.onError}}
      />
    </template>,
  )
  return scene
}
