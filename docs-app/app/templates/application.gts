import { PageNav } from 'kolay/components'
import { title } from '../titles.ts'

const LOGO = `${import.meta.env.BASE_URL}logo.svg`
const SITE = 'https://joegaudet.com/ember-marquetry/'

/** On phones the contents start collapsed, so the page is not pushed below the fold. */
const WIDE = typeof matchMedia === 'function' && matchMedia('(min-width: 861px)').matches

/** The guide's chrome: header, contents and footer. */
<template>
  <header class="guide-header">
    <a class="guide-brand" href={{SITE}}>
      <img src={{LOGO}} alt="" width="26" height="26" />
      <strong>Marquetry</strong>
      <span class="guide-tag">Guide</span>
    </a>
    <nav aria-label="Site">
      <a href={{SITE}}>Home</a>
      <a href="{{SITE}}demo/">Demo</a>
      <a href="{{SITE}}stories/">Stories</a>
      <a href="https://github.com/joegaudet/ember-marquetry">GitHub</a>
    </nav>
  </header>

  <div class="guide-layout">
    <details class="guide-sidebar" open={{WIDE}}>
      <summary>Contents</summary>
      <PageNav aria-label="Guide">
        <:page as |x|>
          <x.Link>{{title x.page.name}}</x.Link>
        </:page>
        <:collection as |x|>
          {{#if x.index}}
            <x.index.Link>{{title x.collection.name}}</x.index.Link>
          {{else}}
            {{title x.collection.name}}
          {{/if}}
        </:collection>
      </PageNav>
    </details>

    <main class="guide-main">
      {{outlet}}
    </main>
  </div>

  <footer class="guide-footer">
    <p>
      Marquetry renders
      <a href="https://joegaudet.com/ember-joinery/">Joinery</a>
      components and
      <a href="https://joegaudet.com/ember-formwright/">Formwright</a>
      forms. The spec format follows
      <a href="https://www.rfc-editor.org/rfc/rfc6902">RFC 6902</a>
      JSON Patch.
    </p>
    <p>
      More open source from
      <a href="https://joegaudet.com/">Joe Gaudet</a>:
      <a href="https://joegaudet.com/harnessed/">harnessed</a>
      ·
      <a href="https://joegaudet.com/ember-formwright/">Formwright</a>
      ·
      <a href="https://joegaudet.com/real-enums/">real-enums</a>
      ·
      <a href="https://joegaudet.com/ember-joinery/">Joinery</a>
      ·
      <a href={{SITE}} aria-current="page">Marquetry</a>
      ·
      <a href="https://joegaudet.com/switchyard/">switchyard</a>
    </p>
  </footer>
</template>
