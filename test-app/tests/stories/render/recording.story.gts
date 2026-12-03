import Component from '@glimmer/component'
import { createStoryProps } from '@jig-ts/ember'
import type { PlayContext } from '@jig-ts/harnessed'
import { replayChunks } from '@ember-marquetry/core'
import { Generation, Render } from '@ember-marquetry/ember'
import { Confirm } from '@ember-marquetry/joinery'
import { RenderHarness } from '@ember-marquetry/test-support'
import { actions, catalog, registry } from 'test-app/demo/catalog'
import charts from '../../../../recordings/charts.json'
import dashboard from '../../../../recordings/dashboard.json'
import gridAreas from '../../../../recordings/grid-areas.json'
import signupForm from '../../../../recordings/signup-form.json'
import signup from '../../../../recordings/signup.json'
import { eventually } from 'test-app/tests/stories/support/play'

type Chunks = { at: number; text: string }[]

// The streams of a model, recorded. The demo plays the same files.
const RECORDINGS: Record<string, Chunks> = {
  dashboard: dashboard.chunks,
  'signup-form': signupForm.chunks,
  signup: signup.chunks,
  charts: charts.chunks,
  'grid-areas': gridAreas.chunks,
}

const props = createStoryProps({
  recording: {
    type: 'select',
    label: 'Recording',
    defaultValue: 'dashboard',
    options: Object.keys(RECORDINGS),
  },
  speed: {
    type: 'number',
    label: 'Speed',
    defaultValue: 0,
    min: 0,
    step: 1,
    description: '0 plays the recording with no wait. 1 plays it at the speed of the model.',
  },
})

interface PlayerSignature {
  Args: { recording: string; speed: number }
}

/** Plays one recording into a `Generation`, and `<Render>` follows the spec while it streams. */
class Player extends Component<PlayerSignature> {
  generation = new Generation({ owner: this, catalog })

  constructor(owner: unknown, args: PlayerSignature['Args']) {
    super(owner as never, args)
    this.generation.run(replayChunks(RECORDINGS[args.recording]!, { speed: args.speed }))
  }

  <template>
    <Render
      @spec={{this.generation.spec}}
      @catalog={{catalog}}
      @registry={{registry}}
      @actions={{actions}}
      @streaming={{this.generation.isStreaming}}
      @Confirm={{Confirm}}
    />
  </template>
}

/** A list with one key: a new recording or speed makes a new player. */
const remake = (...values: unknown[]): string[] => [values.join('|')]

export const story = {
  name: 'Marquetry/Render/Recording',
  parameters: { order: 2 },
  props,
  harness: RenderHarness,
  // The stream ends with no skeleton and no fallback.
  play: async ({ env }: PlayContext<RenderHarness>) => {
    // shortcut: the step wrapper of @jig-ts/harnessed returns promises with no `should`, so the
    // checks use a second harness on the same env; remove when Jig keeps the `should`.
    const harness = new RenderHarness(env)
    await eventually(() => harness.has('page'), 'The dashboard did not arrive.')
    await eventually(() => harness.skeletons.length === 0, 'The stream did not end.')
    await harness.read('fallbacks').should.eql([])
  },
}

export const template = <template>
  {{#each (remake story.props.recording story.props.speed) key="@identity"}}
    <Player @recording={{story.props.recording}} @speed={{story.props.speed}} />
  {{/each}}
</template>
