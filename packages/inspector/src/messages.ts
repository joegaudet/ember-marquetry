import type { Message } from '@ember-marquetry/ember'

/**
 * Each string that `@ember-marquetry/inspector` shows by itself, in English. An app translates
 * them with `translator:main`, as for `@ember-marquetry/ember`.
 */
export const messages = {
  label: {
    id: 'marquetry.inspector.label',
    message: 'Marquetry inspector',
    description: 'The name of the panel. The `@label` argument replaces it.',
  },
  spec: { id: 'marquetry.inspector.tab.spec', message: 'Spec' },
  patches: {
    id: 'marquetry.inspector.tab.patches',
    message: 'Patches',
    description: 'The name of a tab. The number of patches follows it: "Patches (3)".',
  },
  state: { id: 'marquetry.inspector.tab.state', message: 'State' },
  problems: {
    id: 'marquetry.inspector.tab.problems',
    message: 'Problems',
    description: 'The name of a tab. The number of problems follows it: "Problems (2)".',
  },
  noRoot: { id: 'marquetry.inspector.spec.empty', message: 'The spec has no root element.' },
  missing: {
    id: 'marquetry.inspector.node.missing',
    message: 'missing',
    description: 'A badge on an element that the spec names but does not have.',
  },
  cycle: {
    id: 'marquetry.inspector.node.cycle',
    message: 'cycle',
    description: 'A badge on an element that contains itself.',
  },
  inSlot: {
    id: 'marquetry.inspector.node.slot',
    message: 'in slot',
    description: 'Before the name of the slot of an element: "in slot footer".',
  },
  patchesCaption: {
    id: 'marquetry.inspector.patch.caption',
    message: 'The patches of the stream, in order.',
  },
  line: { id: 'marquetry.inspector.patch.line', message: 'Line' },
  operation: { id: 'marquetry.inspector.patch.operation', message: 'Operation' },
  path: { id: 'marquetry.inspector.patch.path', message: 'Path' },
  value: { id: 'marquetry.inspector.patch.value', message: 'Value' },
  noPatches: { id: 'marquetry.inspector.patch.empty', message: 'No patches.' },
  problemsCaption: {
    id: 'marquetry.inspector.problem.caption',
    message: 'The problems of the spec, the stream and the render.',
  },
  source: { id: 'marquetry.inspector.problem.source', message: 'Source' },
  where: { id: 'marquetry.inspector.problem.where', message: 'Where' },
  message: { id: 'marquetry.inspector.problem.message', message: 'Message' },
  noProblems: { id: 'marquetry.inspector.problem.empty', message: 'No problems.' },
} satisfies Record<string, Message>
