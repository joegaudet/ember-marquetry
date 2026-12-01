import { module, test } from 'qunit'
import { createSpecStream } from '@ember-marquetry/core'
import { catalog } from 'test-app/demo/catalog'
import { recordings } from 'test-app/demo/recordings'

module('Unit | demo | catalog and recordings', function () {
  test('it lists each recording in recordings/, with its prompt', function (assert) {
    assert.deepEqual(recordings.map(recording => recording.name).sort(), [
      'charts',
      'dashboard',
      'grid-areas',
      'signup',
      'signup-form',
    ])
    for (const recording of recordings) {
      assert.true(recording.prompt.length > 0, `${recording.name} has a prompt`)
      assert.true(recording.chunks.length > 0, `${recording.name} has chunks`)
    }
  })

  test('the first recording, which the demo selects by default, is not the dashboard', function (assert) {
    assert.notStrictEqual(recordings[0]?.name, 'dashboard')
  })

  test('the catalog that renders is the catalog of the prompt: each recording is valid in it', function (assert) {
    for (const recording of recordings) {
      const stream = createSpecStream()
      for (const chunk of recording.chunks) stream.push(chunk.text)
      stream.end()
      assert.deepEqual(stream.errors, [], `${recording.name}: each line is a patch`)
      assert.deepEqual(catalog.validate(stream.spec), [], `${recording.name}: the spec is valid`)
    }
  })

  test('the prompt names the Joinery, add-on and form components', function (assert) {
    const prompt = catalog.prompt()
    for (const name of ['Card', 'BarChart', 'DataTable', 'CodeBlock', 'Form', 'Field']) {
      assert.true(prompt.includes(name), name)
    }
  })
})
