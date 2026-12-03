import { z } from 'zod'
import { hash } from '@ember/helper'
import { createStoryActions, createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import { defineCatalog, mergeCatalogs, type Spec } from '@ember-marquetry/core'
import { Render } from '@ember-marquetry/ember'
import { Confirm } from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'
import { catalog as joinery, registry } from 'test-app/tests/stories/support/catalog'

// The Joinery catalog, and one app action that asks the user before it runs.
const catalog = mergeCatalogs(
  joinery,
  defineCatalog({
    components: {},
    actions: {
      archive: {
        description: 'Archives the report.',
        params: z.strictObject({ id: z.number() }),
        confirm: { title: 'Archive the report?', description: 'You can restore it later.' },
      },
    },
  }),
)

const props = createStoryProps({
  title: { type: 'string', label: 'Title', defaultValue: 'Weekly report' },
  arrived: {
    type: 'boolean',
    label: 'The note arrived',
    defaultValue: true,
    description: 'Off: the note did not arrive yet, so a skeleton shows while the stream is open.',
  },
  streaming: { type: 'boolean', label: 'Streaming', defaultValue: false },
  unknownType: {
    type: 'boolean',
    label: 'An unknown type',
    defaultValue: false,
    description: 'Adds an element whose type is not in the catalog: a fallback shows.',
  },
})

const actions = createStoryActions({ archive: () => 'archived' })

function specOf(title: string, arrived: boolean, unknownType: boolean): Spec {
  const children = ['note', 'archive', ...(unknownType ? ['chart'] : [])]
  return {
    root: 'card',
    elements: {
      card: { type: 'Card', props: { title }, children },
      ...(arrived && {
        note: { type: 'Text', props: { text: { $template: 'Sales: ${/sales}' } } },
      }),
      archive: {
        type: 'Button',
        props: { label: 'Archive' },
        on: { press: { action: 'archive', params: { id: 7 } } },
      },
      ...(unknownType && { chart: { type: 'Chart3D', props: {} } }),
    },
    state: { sales: '$12,400' },
  } as Spec
}

export const story = {
  name: 'Marquetry/Render/Spec',
  parameters: { order: 1 },
  props,
  actions,
  harness: RenderHarness,
  // The card renders, and the action asks first: a refusal closes the dialog.
  play: async ({ harness, env }: PlayContext<RenderHarness>) => {
    // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
    // checks use a second harness on the same env; remove when Jig keeps the `should`.
    const spec = new RenderHarness(env)
    await spec.text('note').should.equal('Sales: $12,400')
    await spec.read('fallbacks').should.eql([])
    await spec.confirmDialog.should.be.absent()
    await harness.press('archive')
    await spec.confirmDialog.read('title').should.equal('Archive the report?')
    await harness.cancel()
    await spec.confirmDialog.should.be.absent()
  },
}

export const template = <template>
  <Render
    @spec={{specOf story.props.title story.props.arrived story.props.unknownType}}
    @catalog={{catalog}}
    @registry={{registry}}
    @actions={{hash archive=story.actions.archive}}
    @streaming={{story.props.streaming}}
    @Confirm={{Confirm}}
  />
</template>
