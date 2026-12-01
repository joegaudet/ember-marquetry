import { module, test } from 'qunit'
import { areasToCss, checkAreas, isAreaName, parseTrack } from '@ember-marquetry/joinery'

module('Unit | joinery | grid grammar', function () {
  test('parseTrack accepts each size of the grammar', function (assert) {
    const good: Record<string, string> = {
      '1fr': '1fr',
      '2.5fr': '2.5fr',
      '0fr': '0fr',
      '240px': '240px',
      '12rem': '12rem',
      '0.5rem': '0.5rem',
      '50%': '50%',
      auto: 'auto',
      'min-content': 'min-content',
      'max-content': 'max-content',
      'minmax(0, 1fr)': 'minmax(0px, 1fr)',
      'minmax(0px,1fr)': 'minmax(0px, 1fr)',
      'minmax( 200px , 30% )': 'minmax(200px, 30%)',
      'minmax(min-content, max-content)': 'minmax(min-content, max-content)',
      ' 1fr ': '1fr',
    }
    for (const [text, css] of Object.entries(good)) {
      assert.strictEqual(parseTrack(text), css, text)
    }
  })

  test('parseTrack refuses each value that is not in the grammar', function (assert) {
    for (const text of [
      '',
      'fr',
      '1',
      '-1fr',
      '+1fr',
      '1e3px',
      '1 fr',
      '1FR',
      '1em',
      '1vw',
      '1px 1px',
      '.5fr',
      '1.fr',
      '12345678fr',
      'calc(1px + 1px)',
      'repeat(3, 1fr)',
      'fit-content(10px)',
      'minmax(1fr)',
      'minmax(1fr, 1fr, 1fr)',
      'minmax(minmax(1px, 2px), 1fr)',
      'minmax(1fr, 2fr',
      'var(--x)',
      'inherit',
      // Injection attempts.
      '1fr; color: red',
      '1fr;',
      '1fr} body{display:none',
      'url(https://evil.test/a)',
      'url("x")',
      'expression(alert(1))',
      '1fr"',
      "1fr'",
      '"1fr"',
      '1fr/*',
      '1fr\\',
      '1fr\n1fr',
      'minmax(1px, url(x))',
      'minmax(1px; 1fr)',
      '1fr !important',
      '<script>',
    ]) {
      assert.strictEqual(parseTrack(text), null, JSON.stringify(text))
    }
    for (const value of [undefined, null, 1, {}, ['1fr']]) {
      assert.strictEqual(parseTrack(value), null, String(value))
    }
  })

  test('isAreaName accepts identifiers and the empty cell', function (assert) {
    for (const name of ['main', 'side-bar', 'side_bar', 'a1', 'A', '.']) {
      assert.true(isAreaName(name), name)
    }
    for (const name of [
      '',
      '1a',
      '-a',
      '_a',
      'a b',
      'a;b',
      'a"',
      "a'",
      'a}',
      'a{',
      'a(',
      'url(x)',
      'expression(1)',
      'a/b',
      'a\\b',
      'a\nb',
      '..',
      'é',
      'a'.repeat(41),
      4,
      null,
    ]) {
      assert.false(isAreaName(name), JSON.stringify(name))
    }
  })

  test('checkAreas accepts rectangles and refuses other shapes', function (assert) {
    assert.strictEqual(
      checkAreas([
        ['head', 'head'],
        ['side', 'main'],
      ]),
      null,
    )
    assert.strictEqual(
      checkAreas([
        ['a', '.'],
        ['a', 'b'],
      ]),
      null,
    )
    assert.strictEqual(checkAreas([['a']]), null)
    assert.notStrictEqual(checkAreas([]), null, 'no rows')
    assert.notStrictEqual(checkAreas([[]]), null, 'an empty row')
    assert.notStrictEqual(checkAreas([['a', 'b'], ['a']]), null, 'rows of different lengths')
    assert.notStrictEqual(
      checkAreas([
        ['a', 'b'],
        ['b', 'a'],
      ]),
      null,
      'an area in two places',
    )
    assert.notStrictEqual(checkAreas([['a', 'b', 'a']]), null, 'an area with a gap')
    assert.notStrictEqual(
      checkAreas([
        ['a', 'a'],
        ['a', 'b'],
      ]),
      null,
      'an L shape',
    )
    assert.notStrictEqual(checkAreas([['a;b']]), null, 'a bad name')
    assert.notStrictEqual(checkAreas('a'), null, 'not a list')
    assert.notStrictEqual(checkAreas(['a b']), null, 'a row that is not a list')
  })

  test('areasToCss writes one quoted string for each row', function (assert) {
    assert.strictEqual(
      areasToCss([
        ['head', 'head'],
        ['side', '.'],
      ]),
      '"head head" "side ."',
    )
  })
})
