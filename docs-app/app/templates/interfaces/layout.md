# Layout

The layout of `@ember-marquetry/joinery` has three levels: the parts, the page templates and
the free grid. Import its CSS one time:

```ts
import '@ember-marquetry/joinery/marquetry.css'
```

## Parts

- [`Stack`](/components/stack.md) puts its children in a column or a row.
- [`Grid`](/components/grid.md) puts them in equal columns.
- [`Split`](/components/split.md) makes panes that the user can resize. Its children are
  [`SplitPane`](/components/split-pane.md) elements.
- `Card`, `Tabs`, `Accordion`, `Sheet`, `Dialog` and `ScrollArea` also arrange content.

## Page templates

- [`DashboardPage`](/components/dashboard-page.md) has the slots `actions`, `metrics` and
  `aside`.
- [`DetailPage`](/components/detail-page.md) has the slots `breadcrumb`, `actions` and `aside`.
- [`WizardPage`](/components/wizard-page.md) has [`WizardStep`](/components/wizard-step.md)
  children, one step at a time, and Back, Next and Finish buttons.

Each template has a `title`, an optional `description` and an optional `headingLevel`. The
children are the main content.

## The free grid

[`GridAreas`](/components/grid-areas.md) has named areas, and its
[`GridArea`](/components/grid-area.md) children fill them.

```json
{
  "type": "GridAreas",
  "props": {
    "areas": {
      "base": [["header"], ["main"]],
      "md": [
        ["header", "header"],
        ["main", "side"]
      ]
    },
    "columns": { "md": ["2fr", "1fr"] },
    "gap": 4
  },
  "children": ["a-header", "a-main", "a-side"]
}
```

- `areas` is a list of rows. Each row has one area name for each column. Repeat a name to make
  an area larger. `.` is an empty cell. An area must be a rectangle.
- An area name has letters, digits, `_` and `-`, and it starts with a letter.
- A track size is `<n>fr`, `<n>px`, `<n>rem`, `<n>%`, `0`, `auto`, `min-content`,
  `max-content`, or `minmax(a, b)` of those.
- Each `GridArea` names an area of its parent. It does not show at a breakpoint that does not
  have its area.

`validateGridAreas(spec)` finds the problems, and `repairGridAreas(spec)` repairs what it can.

## Breakpoints

A layout prop can have one value, or a value for each breakpoint: `base`, `sm`, `md`, `lg` and
`xl`. `base` applies from a width of zero.

## Try it

Push **Play the free grid**: the recording `recordings/grid-areas.json` builds a page with a
header, the progress and a note at the side. Below it, a `WizardPage` shows one step at a time.

<Example @name="layout-grid-areas" @title="The free grid and a wizard" @fullWidth={{true}} />

## Test support

`@ember-marquetry/joinery/test-support` has `StackHarness`, `GridHarness`, `GridAreasHarness`,
`DashboardPageHarness`, `DetailPageHarness` and `WizardPageHarness`. A harness finds the element
by its spec id.

```ts
import { GridAreasHarness } from '@ember-marquetry/joinery/test-support'

const grid = new GridAreasHarness('layout')
await grid.read('shownAreas').should.eql(['header', 'main', 'side'])
```
