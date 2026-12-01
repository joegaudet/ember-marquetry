import { defineConfig } from 'vitest/config'

// One run covers the unit tests of every plain TypeScript package and example.
export default defineConfig({
  test: {
    include: ['packages/*/tests/**/*.test.ts', 'examples/*/tests/**/*.test.ts'],
  },
})
