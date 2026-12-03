import { createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import { Render } from '@ember-marquetry/ember'
import { Confirm } from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'
import { actions, catalog, exampleOf, namesIn, registry } from './catalog'

/**
 * The story of one group of the catalog: `<Render>` shows the example spec of the component
 * that the Component control selects. Its play function checks that the spec renders with no
 * fallback.
 */
export function catalogStory(group: string, order: number) {
  const names = namesIn(group)
  const props = createStoryProps({
    component: { type: 'select', label: 'Component', defaultValue: names[0]!, options: names },
  })

  const story = {
    name: `Marquetry/Catalog/${group}`,
    parameters: { order },
    props,
    harness: RenderHarness,
    play: async ({ env }: PlayContext<RenderHarness>) => {
      // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
      // checks use a second harness on the same env; remove when Jig keeps the `should`.
      const spec = new RenderHarness(env)
      await spec.read('fallbacks').should.eql([])
      await spec.read('has', exampleOf(props.component).root!).should.be.true()
    },
  }

  const template = <template>
    <Render
      @spec={{exampleOf story.props.component}}
      @catalog={{catalog}}
      @registry={{registry}}
      @actions={{actions}}
      @Confirm={{Confirm}}
    />
  </template>

  return { story, template }
}
