import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { replayChunks, type Spec } from '@ember-marquetry/core'
import { Generation, Render } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import recording from '../../../recordings/grid-areas.json'

// A page template: one step at a time, with Back, Next and Finish buttons.
const wizard: Spec = {
  root: 'wizard',
  state: { step: 0, name: '', plan: 'free' },
  elements: {
    wizard: {
      type: 'WizardPage',
      props: { title: 'Make a project', headingLevel: 2, step: { $bind: '/step' } },
      children: ['name-step', 'plan-step'],
    },
    'name-step': { type: 'WizardStep', props: { label: 'Name' }, children: ['name'] },
    'plan-step': { type: 'WizardStep', props: { label: 'Plan' }, children: ['plan'] },
    name: { type: 'Input', props: { label: 'Project name', value: { $bind: '/name' } } },
    plan: {
      type: 'RadioGroup',
      props: {
        label: 'Plan',
        value: { $bind: '/plan' },
        options: [
          { value: 'free', label: 'Free' },
          { value: 'team', label: 'Team' },
        ],
      },
    },
  },
}

export default class LayoutGridAreas extends Component {
  generation = new Generation({ owner: this, catalog })

  play = () => this.generation.run(replayChunks(recording.chunks, { speed: 4 }))

  <template>
    <div class="demo demo-wide">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play the free grid</Button>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
      />
      <Render @spec={{wizard}} @catalog={{catalog}} @registry={{registry}} />
    </div>
  </template>
}
