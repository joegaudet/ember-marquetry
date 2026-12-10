import ts from 'typescript'
import { defineConfig } from 'vitest/config'

// One run covers the unit tests of every plain TypeScript package and example.
export default defineConfig({
  plugins: [
    {
      // Vite 8 leaves TC39 decorators in place, and Node cannot parse them. TypeScript lowers
      // them first, as `tsc --build` does for the published files.
      name: 'lower-decorators',
      enforce: 'pre',
      transform(code, id) {
        if (!/\.ts$/.test(id) || id.includes('/node_modules/') || !/^\s*@\w/m.test(code))
          return null
        const out = ts.transpileModule(code, {
          fileName: id,
          compilerOptions: {
            target: ts.ScriptTarget.ES2022,
            module: ts.ModuleKind.ESNext,
            useDefineForClassFields: true,
            verbatimModuleSyntax: true,
            sourceMap: true,
          },
        })
        return { code: out.outputText, map: out.sourceMapText }
      },
    },
  ],
  test: {
    include: ['packages/*/tests/**/*.test.ts', 'examples/*/tests/**/*.test.ts'],
  },
})
