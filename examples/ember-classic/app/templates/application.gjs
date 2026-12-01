import Component from '@glimmer/component'
import { z } from 'zod'
import { defineCatalog, mergeCatalogs, replayChunks } from '@ember-marquetry/core'
import { Generation, mergeRegistries, Render } from '@ember-marquetry/ember'
import { createFormwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import config from 'ember-classic/config/environment'

// The Joinery catalog, the forms, and the action that the sign-up form starts.
const catalog = mergeCatalogs(
  joinery,
  createFormwrightCatalog(),
  defineCatalog({
    components: {},
    actions: {
      createAccount: {
        description: 'Creates the account.',
        params: z.strictObject({ name: z.string(), email: z.string(), plan: z.string() }),
      },
    },
  }),
)
const registry = mergeRegistries(joineryRegistry, formwrightRegistry)
// An example app has no server, so the action only returns the account that it got.
const actions = { createAccount: params => params }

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
    <h1>Marquetry in a classic app</h1>
    <p>
      This app replays two recorded model streams through Marquetry's renderer, with the Joinery
      catalog and the Formwright forms. CI builds it and runs its smoke test.
    </p>
    <Replay @recording={{config.recordings.dashboard}} />
    <Replay @recording={{config.recordings.signupForm}} />
  </main>
</template>
