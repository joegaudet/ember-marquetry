// The Ember Workbench footer: the copy of the kit in scripts/workbench-footer/ has no hand edit,
// and each footer that workbench-footer.json names (docs/site and the guide) is current. When
// this test fails, run `node scripts/workbench-footer/footer.mjs`.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { fileURLToPath } from 'node:url'

import { check } from './workbench-footer/footer.mjs'

const root = fileURLToPath(new URL('..', import.meta.url))

test('each Workbench footer is current', () => {
  assert.deepEqual(check(root), [])
})
