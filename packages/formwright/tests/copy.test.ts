import { describe, expect, it } from 'vitest'
import { WorkingCopy } from '../src/copy.ts'

describe('WorkingCopy', () => {
  it('gives a deep copy, and the same copy for the same source', () => {
    const source = { name: 'Ada', address: { city: 'London' } }
    const copy = new WorkingCopy()
    const first = copy.of(source)
    expect(first).toEqual(source)
    expect(first).not.toBe(source)
    expect(first.address).not.toBe(source.address)
    expect(copy.of(source)).toBe(first)
  })

  it('follows a new source while there are no edits', () => {
    const copy = new WorkingCopy()
    copy.of({ name: 'Ada' })
    expect(copy.of({ name: 'Grace' })).toEqual({ name: 'Grace' })
  })

  it('keeps the edits when the source changes, until a reset', () => {
    const copy = new WorkingCopy()
    const first = copy.of({ name: 'Ada', email: '' })
    first['email'] = 'ada@example.com'
    copy.edited = true
    expect(copy.of({ name: 'Grace', email: '' })).toBe(first)

    copy.reset()
    expect(copy.edited).toBe(false)
    expect(copy.of({ name: 'Grace', email: '' })).toEqual({ name: 'Grace', email: '' })
  })
})
