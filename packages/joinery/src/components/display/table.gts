import type { TOC } from '@ember/component/template-only'
import { Table as JoineryTable } from '@ember-joinery/ember'
import type { DisplayDefinitions } from '../../catalog/display.ts'
import type { SignatureOf } from '../../types.ts'

type Cell = string | number | boolean | null | undefined

/** The text of one cell. A row can have no value for a column. */
function cell(row: Readonly<Record<string, Cell>>, key: string): string {
  const value = Object.hasOwn(row, key) ? row[key] : undefined
  return value === null || value === undefined ? '' : String(value)
}

export const Table: TOC<SignatureOf<DisplayDefinitions, 'Table'>> = <template>
  <JoineryTable @name={{@id}} ...attributes as |table|>
    {{#if @props.caption}}<table.Caption>{{@props.caption}}</table.Caption>{{/if}}
    <table.Header>
      <table.Row>
        {{#each @props.columns as |column|}}
          <table.Head data-align={{column.align}} class="mq-table-cell">{{column.label}}</table.Head>
        {{/each}}
      </table.Row>
    </table.Header>
    <table.Body>
      {{#each @props.rows as |row|}}
        <table.Row>
          {{#each @props.columns as |column|}}
            <table.Cell data-align={{column.align}} class="mq-table-cell">
              {{cell row column.key}}
            </table.Cell>
          {{/each}}
        </table.Row>
      {{/each}}
    </table.Body>
  </JoineryTable>
</template>
