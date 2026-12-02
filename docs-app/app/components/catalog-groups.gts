import { catalogExamples, GROUPS } from '../guide-catalog.ts'
import config from 'docs-app/config/environment'
import { pageName } from '../page-name.ts'

/** The components of each group, A–Z, with a link to the page of each one. */
const groups = GROUPS.map(group => ({
  group,
  id: `group-${group.toLowerCase().replace(/\s+/g, '-')}`,
  components: Object.keys(catalogExamples)
    .filter(name => catalogExamples[name]!.group === group)
    .sort()
    .map(name => ({ name, href: `${config.rootURL}components/${pageName(name)}.md` })),
}))

/** The overview of the Components section: the catalog components in their groups. */
export const CatalogGroups = <template>
  {{#each groups as |entry|}}
    <h2 id={{entry.id}}>{{entry.group}}</h2>
    <ul class="section-list" data-test-catalog-group={{entry.group}}>
      {{#each entry.components as |item|}}
        <li><a href={{item.href}}>{{item.name}}</a></li>
      {{/each}}
    </ul>
  {{/each}}
</template>
