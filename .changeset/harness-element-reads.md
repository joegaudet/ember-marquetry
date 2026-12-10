---
'@ember-marquetry/test-support': patch
'@ember-marquetry/joinery': patch
---

The base `Harness` reads elements with a `should`: `textOf`, `attributeOf`, `tagNameOf`,
`inputValue`, `isFocused` and `countOf`. Each takes an element or a CSS selector in the scope of
the harness. `clickOn` and `fillInto` are now public, and `fillInto` types into the first form
control of an element. `elementAt` gives the element for a selector. The new `the(value)` gives a plain value a `should`. `PageHarness` gets
`titleElement`.
