import { defineConfig } from 'tsup'

// JS only: `tsc --build` writes the declarations next to it.
export default defineConfig([
  {
    entry: ['src/index.ts', 'src/proxy-page.ts'],
    format: ['esm'],
    target: 'es2022',
    dts: false,
    sourcemap: true,
    clean: false,
    treeshake: true,
  },
  {
    // The script of the sandbox proxy page: one file with no imports, for a static host.
    entry: { proxy: 'src/proxy-entry.ts' },
    format: ['iife'],
    target: 'es2022',
    dts: false,
    sourcemap: false,
    clean: false,
    minify: true,
  },
])
