import { z } from 'zod'
import { defineCatalog, mergeCatalogs, type Spec } from '@ember-marquetry/core'

const catalog = defineCatalog({
  components: {
    Heading: {
      description: 'A heading.',
      props: z.strictObject({ text: z.string() }),
    },
    Stack: {
      description: 'Children in a column.',
      props: z.strictObject({ gap: z.number().optional() }),
      children: true,
    },
  },
})

const buttons = defineCatalog({
  components: {
    Button: {
      description: 'A button.',
      props: z.strictObject({ label: z.string() }),
      events: ['press'],
    },
    Badge: { description: 'A small label.', props: z.strictObject({ text: z.string() }) },
  },
})

// A spec with three problems: a type that is not in the catalog, a prop of the wrong type,
// and a prop that the schema does not list.
const spec: Spec = {
  root: 'main',
  state: {},
  elements: {
    main: { type: 'Stack', props: { gap: 4 }, children: ['title', 'ticker', 'note'] },
    title: { type: 'Heading', props: { text: 'Orders', color: 'red' } },
    ticker: { type: 'Marquee', props: {} },
    note: { type: 'Heading', props: { text: 42 } },
  },
}

const issues = catalog
  .validate(spec)
  .map(issue => `${issue.code} at ${issue.elementId}`)
  .join('\n')
const repaired = catalog.repair(spec)
const repairs = repaired.repairs
  .map(repair => `${repair.kind} at ${repair.elementId}`)
  .join('\n')
const prompt = catalog.prompt({ rules: ['Use one Heading at the top.'] })
const picked = Object.keys(catalog.pick(['Heading', 'Stack']).components).join(', ')
const merged = Object.keys(mergeCatalogs(catalog, buttons).components).join(', ')
const promptStart = prompt.slice(prompt.indexOf('### Heading'), prompt.indexOf('### Heading') + 120)

<template>
  <div class="demo demo-wide">
    <p><strong>catalog.validate(spec)</strong></p>
    <pre class="demo-output" data-test-issues>{{issues}}</pre>
    <p><strong>catalog.repair(spec).repairs</strong></p>
    <pre class="demo-output" data-test-repairs>{{repairs}}</pre>
    <p><strong>catalog.prompt()</strong>: {{prompt.length}} characters. The part for Heading:</p>
    <pre class="demo-output" data-test-prompt>{{promptStart}}</pre>
    <p><strong>catalog.pick(['Heading', 'Stack'])</strong>: <span data-test-pick>{{picked}}</span></p>
    <p><strong>mergeCatalogs(catalog, buttons)</strong>:
      <span data-test-merged>{{merged}}</span></p>
  </div>
</template>
