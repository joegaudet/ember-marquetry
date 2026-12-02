import { existsSync, mkdtempSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { describe, expect, it } from 'vitest'
import { install } from '../src/index'

const repo = () => mkdtempSync(join(tmpdir(), 'marquetry-skills-'))

describe('install', () => {
  it('writes the skill into .claude/skills, and reports what it wrote', () => {
    const dir = repo()
    const written = install(dir)
    const skill = join(dir, '.claude/skills/marquetry/SKILL.md')
    expect(written).toEqual([skill])
    expect(readFileSync(skill, 'utf8')).toMatch(/^---\nname: marquetry\ndescription: /)
  })

  it('writes nothing with dryRun', () => {
    const dir = repo()
    expect(install(dir, { dryRun: true })).toHaveLength(1)
    expect(existsSync(join(dir, '.claude'))).toBe(false)
  })

  it('replaces an older copy, and keeps the other skills of the repo', () => {
    const dir = repo()
    mkdirSync(join(dir, '.claude/skills/marquetry'), { recursive: true })
    mkdirSync(join(dir, '.claude/skills/other'), { recursive: true })
    writeFileSync(join(dir, '.claude/skills/marquetry/SKILL.md'), 'old')
    writeFileSync(join(dir, '.claude/skills/other/SKILL.md'), 'mine')
    install(dir)
    expect(readFileSync(join(dir, '.claude/skills/marquetry/SKILL.md'), 'utf8')).not.toBe('old')
    expect(readFileSync(join(dir, '.claude/skills/other/SKILL.md'), 'utf8')).toBe('mine')
  })
})

describe('the skill', () => {
  const text = readFileSync(
    join(import.meta.dirname, '../assets/skills/marquetry/SKILL.md'),
    'utf8',
  )

  it('names the public API that an agent needs', () => {
    for (const name of [
      'defineCatalog',
      'defineRegistry',
      '<Render',
      'Generation',
      'streamFrom',
      'scriptedStream',
      'RenderHarness',
      'z.strictObject',
      '$bind',
    ]) {
      expect(text, name).toContain(name)
    }
  })

  it('states the safety rules', () => {
    expect(text).toMatch(/never render HTML/i)
    expect(text).toMatch(/API key/i)
  })
})
