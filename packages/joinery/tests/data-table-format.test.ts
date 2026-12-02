import { describe, expect, it } from 'vitest'
import { formatCell } from '../src/add-ons/data-table/format.ts'

const en = { locale: 'en-US' }

describe('formatCell', () => {
  it('shows text as it is, and nothing for an empty value', () => {
    expect(formatCell('<b>A2</b>', 'text', en)).toBe('<b>A2</b>')
    expect(formatCell(12, undefined, en)).toBe('12')
    expect(formatCell(true, 'text', en)).toBe('true')
    expect(formatCell(null, 'number', en)).toBe('')
    expect(formatCell(undefined, 'currency', en)).toBe('')
  })

  it('formats numbers, money and percentages in the locale', () => {
    expect(formatCell(1234.5, 'number', en)).toBe('1,234.5')
    expect(formatCell(316, 'currency', en)).toBe('$316.00')
    expect(formatCell(316, 'currency', { locale: 'en-US', currency: 'EUR' })).toBe('€316.00')
    expect(formatCell(0.25, 'percent', en)).toBe('25%')
    expect(formatCell('42', 'number', en)).toBe('42')
  })

  it('formats a date in UTC, so a date with no time keeps its day', () => {
    expect(formatCell('2024-03-05', 'date', en)).toBe('Mar 5, 2024')
    expect(formatCell(Date.UTC(2024, 0, 31), 'date', en)).toBe('Jan 31, 2024')
  })

  it('shows the value as text when it is not a number or a date', () => {
    expect(formatCell('soon', 'date', en)).toBe('soon')
    expect(formatCell('many', 'currency', en)).toBe('many')
    expect(formatCell(5, 'currency', { locale: 'en-US', currency: 'XX' })).toBe('5')
  })

  it('a badge is the value as text', () => {
    expect(formatCell('paid', 'badge', en)).toBe('paid')
  })
})
