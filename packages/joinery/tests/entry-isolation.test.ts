import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, relative } from 'node:path'
import { describe, expect, it } from 'vitest'

/** The packages and the files that only the add-on subpaths can import. */
const ADD_ON_PACKAGES = [
  '@ember-joinery/chart',
  '@ember-joinery/data-table',
  '@ember-joinery/code-block',
  '@ember-marquetry/a2ui',
]
const ADD_ON_FILES = [/^add-ons\//, /^(chart|data-table|code-block|a2ui)\.ts$/]

/** The specifiers of the static imports, the re-exports and the dynamic imports of a module. */
function specifiers(source: string): string[] {
  const code = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '')
  const found = code.matchAll(
    /^\s*(?:import|export)\b[^'"]*?\bfrom\s+['"]([^'"]+)['"]|^\s*import\s+['"]([^'"]+)['"]|\bimport\(\s*['"]([^'"]+)['"]\s*\)/gm,
  )
  return [...found].map(match => match[1] ?? match[2] ?? match[3] ?? '')
}

/**
 * Follows the relative imports from `entry`, and returns each import that the main entry must
 * not have: an add-on package, or an add-on file. A path is relative to `src`.
 */
export function forbiddenImports(src: string, entry: string): string[] {
  const seen = new Set<string>()
  const problems: string[] = []
  const visit = (file: string) => {
    if (seen.has(file)) return
    seen.add(file)
    const path = relative(src, file)
    if (ADD_ON_FILES.some(pattern => pattern.test(path))) problems.push(path)
    for (const spec of specifiers(readFileSync(file, 'utf8'))) {
      if (spec.startsWith('.')) visit(join(dirname(file), spec))
      else if (ADD_ON_PACKAGES.some(name => spec === name || spec.startsWith(`${name}/`)))
        problems.push(`${path} imports ${spec}`)
    }
  }
  visit(join(src, entry))
  return problems
}

describe('the main entry', () => {
  it('the scanner finds an add-on package and an add-on file through relative imports', () => {
    const src = mkdtempSync(join(tmpdir(), 'joinery-entry-'))
    mkdirSync(join(src, 'add-ons/chart'), { recursive: true })
    writeFileSync(join(src, 'index.ts'), "export { a } from './a.ts'\n")
    writeFileSync(
      join(src, 'a.ts'),
      "import { b } from './add-ons/chart/b.ts'\nexport const a = b\n",
    )
    writeFileSync(
      join(src, 'add-ons/chart/b.ts'),
      "import { ChartContainer } from '@ember-joinery/chart'\nexport const b = ChartContainer\n",
    )

    expect(forbiddenImports(src, 'index.ts')).toEqual([
      'add-ons/chart/b.ts',
      'add-ons/chart/b.ts imports @ember-joinery/chart',
    ])
  })

  it('imports no add-on package and no add-on file', () => {
    const src = join(import.meta.dirname, '../src')
    expect(forbiddenImports(src, 'index.ts')).toEqual([])
  })
})
