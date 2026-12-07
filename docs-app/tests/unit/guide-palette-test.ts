import { module, test } from 'qunit'
import { entriesOf } from 'docs-app/guide-palette'

const PAGE = [
  '# Installation',
  '',
  'It needs **no server**.',
  '',
  '```ts',
  '# a comment in code, not a heading',
  '```',
  '',
  '## Forms: `setupMarquetryForms`',
  '',
  'Call it [once](../concepts/catalog.md) in the app.',
  '',
  '### Show a spec',
].join('\n')

module('Unit | guide palette', function () {
  test('a page gives one entry, and each h2 and h3 one more', function (assert) {
    assert.deepEqual(entriesOf('getting-started/installation.md', PAGE), [
      {
        id: '/getting-started/installation.md',
        title: 'Installation',
        page: 'Installation',
        text: 'It needs no server.',
      },
      {
        id: '/getting-started/installation.md#forms-setupmarquetryforms',
        title: 'Forms: setupMarquetryForms',
        page: 'Installation',
        text: 'Call it once in the app.',
      },
      {
        id: '/getting-started/installation.md#show-a-spec',
        title: 'Show a spec',
        page: 'Installation',
        text: '',
      },
    ])
  })

  test('a heading that a page repeats gets a new anchor, as GitHub gives it', function (assert) {
    const ids = entriesOf('concepts/flags.md', '# Flags\n## Setup\n## Setup\n## Setup').map(
      entry => entry.id,
    )
    assert.deepEqual(ids, [
      '/concepts/flags.md',
      '/concepts/flags.md#setup',
      '/concepts/flags.md#setup-1',
      '/concepts/flags.md#setup-2',
    ])
  })
})
