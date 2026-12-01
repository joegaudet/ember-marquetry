import Component from '@glimmer/component'
import { replayChunks } from '@ember-marquetry/core'
import { Generation, Render } from '@ember-marquetry/ember'
import config from 'ember-vite-basic/config/environment'
import { actions, catalog, registry } from 'ember-vite-basic/marquetry'

// The tests play the recordings with no wait.
const speed = config.environment === 'test' ? 0 : 1

/** Plays one recorded stream through `<Render>`. */
class Replay extends Component {
  generation = new Generation({ owner: this, catalog })

  constructor(owner, args) {
    super(owner, args)
    this.generation.run(replayChunks(args.recording.chunks, { speed }))
  }

  <template>
    <Render
      @spec={{this.generation.spec}}
      @catalog={{catalog}}
      @registry={{registry}}
      @streaming={{this.generation.isStreaming}}
      @actions={{actions}}
    />
  </template>
}

// The page: a dashboard and a sign-up form, each from a recorded stream.
<template>
  <main>
    <h1>Marquetry in a Vite app</h1>
    <p>
      This app replays two recorded model streams through Marquetry's renderer, with the Joinery
      catalog and the Formwright forms. CI builds it and runs its smoke test.
    </p>
    <Replay @recording={{config.recordings.dashboard}} />
    <Replay @recording={{config.recordings.signupForm}} />
  </main>
</template>
