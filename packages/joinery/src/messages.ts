import type { Message } from '@ember-marquetry/ember'

/**
 * Each string that `@ember-marquetry/joinery` shows by itself, in English. The translator of
 * the app (`translator:main`) translates them, as for `@ember-marquetry/ember` and Joinery.
 */
export const messages = {
  wizardBack: { id: 'marquetry.wizard.back', message: 'Back' },
  wizardNext: { id: 'marquetry.wizard.next', message: 'Next' },
  wizardFinish: { id: 'marquetry.wizard.finish', message: 'Finish' },
  wizardSteps: {
    id: 'marquetry.wizard.steps',
    message: 'Steps',
    description: 'The accessible name of the list of steps of a wizard page.',
  },
  comboboxEmpty: {
    id: 'marquetry.combobox.empty',
    message: 'No results.',
    description: 'A combobox shows it when no option matches the text.',
  },
  alertDialogCancel: {
    id: 'marquetry.alert-dialog.cancel',
    message: 'Cancel',
    description: 'The cancel button of an alert dialog, when the spec gives no label.',
  },
  commandLabel: {
    id: 'marquetry.command.label',
    message: 'Search commands',
    description:
      'The accessible name of the search box of a command menu, when the spec gives none.',
  },
  commandEmpty: {
    id: 'marquetry.command.empty',
    message: 'No results.',
    description: 'A command menu shows it when no item matches the search.',
  },
  dataTableEmpty: {
    id: 'marquetry.data-table.empty',
    message: 'No results.',
    description: 'A data table shows it when no row matches the filter.',
  },
  dataTableFilter: {
    id: 'marquetry.data-table.filter',
    message: 'Filter rows',
    description: 'The accessible name of the filter box of a data table.',
  },
  dataTableSelectAll: {
    id: 'marquetry.data-table.select-all',
    message: 'Select all rows on the page',
    description: 'The accessible name of the checkbox in the header of a data table.',
  },
  dataTableSelectRow: {
    id: 'marquetry.data-table.select-row',
    message: 'Select row',
    description: 'The accessible name of the checkbox on each row of a data table.',
  },
  dataTablePrevious: { id: 'marquetry.data-table.previous', message: 'Previous' },
  dataTableNext: { id: 'marquetry.data-table.next', message: 'Next' },
  a2uiModalTitle: {
    id: 'marquetry.a2ui.modal-title',
    message: 'Dialog',
    description: 'The accessible name of an A2UI Modal that has no accessibility label.',
  },
} satisfies Record<string, Message>
