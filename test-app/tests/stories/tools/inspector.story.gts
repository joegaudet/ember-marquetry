import { createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import type { Spec } from '@ember-marquetry/core'
import { Inspector } from '@ember-marquetry/inspector'
import { InspectorHarness } from '@ember-marquetry/inspector/test-support'
import { catalog } from 'test-app/tests/stories/support/catalog'

const props = createStoryProps({
  missingChild: {
    type: 'boolean',
    label: 'A missing child',
    defaultValue: false,
    description: 'The card names a child that the spec does not have.',
  },
  unknownType: {
    type: 'boolean',
    label: 'An unknown type',
    defaultValue: false,
    description: 'An element has a type that is not in the catalog.',
  },
  streaming: { type: 'boolean', label: 'Streaming', defaultValue: false },
  label: { type: 'string', label: 'Label', defaultValue: 'Marquetry inspector' },
})

function specOf(missingChild: boolean, unknownType: boolean): Spec {
  return {
    root: 'card',
    elements: {
      card: {
        type: 'Card',
        props: { title: 'Weekly report' },
        children: ['note', ...(missingChild ? ['chart'] : [])],
      },
      note: { type: unknownType ? 'Note3D' : 'Text', props: { text: { $state: '/note' } } },
    },
    state: { note: 'Sales went up.' },
  } as Spec
}

export const story = {
  name: 'Marquetry/Tools/Inspector',
  parameters: { order: 4 },
  props,
  harness: InspectorHarness,
  // The Spec tab shows the tree, and the State tab shows the state.
  play: async ({ harness, env }: PlayContext<InspectorHarness>) => {
    // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
    // checks use a second harness on the same env; remove when Jig keeps the `should`.
    const inspector = new InspectorHarness(env)
    await harness.select('spec')
    await inspector.read('tree').should.deep.include({ id: 'note', type: 'Text', depth: 1 })
    await harness.select('state')
    await inspector.read('state').should.eql({ note: 'Sales went up.' })
    await harness.select('spec')
  },
}

export const template = <template>
  <Inspector
    @spec={{specOf story.props.missingChild story.props.unknownType}}
    @catalog={{catalog}}
    @streaming={{story.props.streaming}}
    @label={{story.props.label}}
  />
</template>
