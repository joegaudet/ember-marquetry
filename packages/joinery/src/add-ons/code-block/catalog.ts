import { z } from 'zod'
import type { Definitions } from '../../types.ts'

/**
 * The languages that `@ember-joinery/code-block` highlights with no setup: the list of
 * `registeredLanguages()`, without the aliases.
 */
export const CODE_LANGUAGES = [
  'bash',
  'css',
  'diff',
  'html',
  'javascript',
  'json',
  'jsx',
  'markdown',
  'python',
  'sql',
  'tsx',
  'typescript',
  'yaml',
] as const

/** The code block add-on: `@ember-marquetry/joinery/code-block`. */
export function codeBlockDefinitions() {
  return {
    CodeBlock: {
      description:
        'A block of code or terminal output, with an optional file name, line numbers and a copy button. The code shows as text.',
      props: z.strictObject({
        code: z.string().describe('The code, as plain text. Lines end with "\\n".'),
        language: z
          .enum(CODE_LANGUAGES)
          .optional()
          .describe('The language that colours the code. Without it, the code is plain text.'),
        filename: z.string().optional().describe('The file name or a label above the code.'),
        lineNumbers: z.boolean().optional().describe('Default: false.'),
        copy: z
          .boolean()
          .optional()
          .describe('Default: true. Shows a button that copies the code.'),
      }),
    },
  } satisfies Definitions
}

export type CodeBlockDefinitions = ReturnType<typeof codeBlockDefinitions>
