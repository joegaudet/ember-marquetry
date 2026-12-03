import { defineConfig } from 'vite'
import { extensions, classicEmberSupport, ember } from '@embroider/vite'
import { babel } from '@rollup/plugin-babel'
import { jig } from '@jig-ts/vite'

export default defineConfig({
  // The demo build (`pnpm demo:build`) is served from joegaudet.com/ember-marquetry/demo/. The
  // Jig build sets its own base, so the stories run from any folder.
  ...(process.env.MARQUETRY_DEMO && { base: '/ember-marquetry/demo/' }),
  plugins: [
    // The stories page: `pnpm start` serves it at /jig/, `pnpm build:jig` builds it to dist-jig.
    jig(),
    classicEmberSupport(),
    ember(),
    babel({ babelHelpers: 'runtime', extensions }),
  ],
})
