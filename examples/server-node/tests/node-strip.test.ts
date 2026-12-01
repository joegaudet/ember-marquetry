import { spawnSync } from 'node:child_process'
import { join } from 'node:path'
import { describe, expect, it } from 'vitest'

const root = join(import.meta.dirname, '..')

// The `start` and `live` scripts run the sources with Node's type stripping, not with Vitest.
// Node refuses TypeScript syntax that needs a transform, such as a parameter property.
describe('the sources run with node --experimental-strip-types', () => {
  for (const file of [
    'src/handler.ts',
    'src/stream-spec.ts',
    'src/record.ts',
    'src/catalog.ts',
    'src/serve.ts',
  ]) {
    it(`loads ${file}`, () => {
      const result = spawnSync(
        process.execPath,
        ['--experimental-strip-types', '--input-type=module', '-e', `await import('./${file}')`],
        { cwd: root, encoding: 'utf8' },
      )
      expect(result.stderr).not.toContain('ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX')
      expect(result.status).toBe(0)
    })
  }
})
