import { describe, expect, it } from 'vitest'
import { getAt, joinPointer, parsePointer } from '../src/index'

describe('JSON pointers', () => {
  it('parses segments and unescapes ~0 and ~1', () => {
    expect(parsePointer('')).toEqual([])
    expect(parsePointer('/a/b')).toEqual(['a', 'b'])
    expect(parsePointer('/a~1b/c~0d')).toEqual(['a/b', 'c~d'])
  })

  it('rejects a pointer that does not start with a slash', () => {
    expect(() => parsePointer('a/b')).toThrow(/must start with/)
  })

  it('joins segments and escapes them', () => {
    expect(joinPointer(['a/b', 'c~d', 0])).toBe('/a~1b/c~0d/0')
    expect(joinPointer([])).toBe('')
  })

  it('reads values, and returns undefined for a path that does not exist', () => {
    const doc = { user: { tags: ['a', 'b'] } }
    expect(getAt(doc, '/user/tags/1')).toBe('b')
    expect(getAt(doc, '')).toBe(doc)
    expect(getAt(doc, '/user/none/deep')).toBeUndefined()
  })

  it('does not read from the prototype chain', () => {
    expect(getAt({}, '/constructor')).toBeUndefined()
    expect(getAt({}, '/__proto__')).toBeUndefined()
  })
})
