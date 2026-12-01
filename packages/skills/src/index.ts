// Copies the shipped skills into the .claude/skills/ directory of a repo.
import { cpSync, readdirSync } from 'node:fs'
import { dirname, join, relative } from 'node:path'
import { fileURLToPath } from 'node:url'

const assets = join(dirname(fileURLToPath(import.meta.url)), '..', 'assets', 'skills')

function files(dir: string): string[] {
  return readdirSync(dir, { withFileTypes: true }).flatMap(entry =>
    entry.isDirectory() ? files(join(dir, entry.name)) : [join(dir, entry.name)],
  )
}

/**
 * Writes the skills into `<repo>/.claude/skills/` and replaces older copies. Other skills in
 * that directory stay. Returns the paths that it wrote.
 */
export function install(repo: string, { dryRun = false }: { dryRun?: boolean } = {}): string[] {
  const target = join(repo, '.claude', 'skills')
  const written = files(assets).map(file => join(target, relative(assets, file)))
  if (!dryRun) cpSync(assets, target, { recursive: true })
  return written
}
