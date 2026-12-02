#!/usr/bin/env node
import { install } from './index'

const dryRun = process.argv.includes('--dry-run')
for (const file of install(process.cwd(), { dryRun })) {
  console.log(`${dryRun ? 'would write' : 'wrote'} ${file}`)
}
