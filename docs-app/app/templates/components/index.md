# Components

The catalog of `@ember-marquetry/joinery` has 69 Joinery components in six groups. It also has the
components of the chart, data table and code block add-ons. A model can use only these components.
The build of the guide generates each page from the catalog. A page shows the description that the
model reads, the props from `catalog.jsonSchema()`, the children, slots and events. It also has a
live example spec that `<Render>` shows.

The [stories](https://ember-workbench.dev/marquetry/stories/) show the same example specs in Jig.
Each group has one story, with a control that selects the component.

To make a catalog with other URL hosts or more icons, see
[the catalog](/concepts/catalog.md). The A2UI components are on [A2UI](/adapters/a2ui.md).

<CatalogGroups />
