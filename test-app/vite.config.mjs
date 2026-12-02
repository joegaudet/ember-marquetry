import { defineConfig } from 'vite'
import { extensions, classicEmberSupport, ember } from '@embroider/vite'
import { babel } from '@rollup/plugin-babel'

export default defineConfig({
  // The demo build (`pnpm demo:build`) is served from joegaudet.com/ember-marquetry/demo/.
  base: process.env.MARQUETRY_DEMO ? '/ember-marquetry/demo/' : '/',
  plugins: [classicEmberSupport(), ember(), babel({ babelHelpers: 'runtime', extensions })],
})
