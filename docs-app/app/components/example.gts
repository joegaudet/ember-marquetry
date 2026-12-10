import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { Button, NativeSelect, Tabs, Toggle, ToggleGroup } from '@ember-joinery/ember'
import { htmlSafe } from '@ember/template'
import { waitForPromise } from '@ember/test-waiters'
import { loadExample, type LoadedExample } from '../examples/index.ts'
import { highlight } from '../highlight.ts'
import {
  BASE_COLORS,
  DEFAULT_THEME,
  RADII,
  STYLES,
  WIDTHS,
  pageIsDark,
  stageTokens,
  titleOf,
} from '../preview.ts'
import PreviewFrame from './preview-frame.gts'

type Tab = 'preview' | 'template' | 'test'

const eqDir = (dir: string | undefined, value: string) => dir === value

interface ExampleSignature {
  Element: HTMLElement
  Args: {
    /** The file name in docs-app/app/examples, without `.gts`. */
    name: string
    title?: string
    /** Where the preview places the example, as upstream's `align`. Centred by default. */
    align?: 'center' | 'start' | 'end'
    /**
     * The preview's text direction, as upstream's `direction`: `rtl` for its right-to-left
     * (`*-rtl`) examples. It sets `dir` on the preview, as the parity route's `?dir=rtl` does,
     * and Joinery's components take their direction from the nearest `dir`. Without it, the
     * preview follows the page.
     */
    dir?: 'ltr' | 'rtl'
    /**
     * Stretches the example across the preview, for one upstream shows full width: the chart
     * demo (its preview's `[&_.preview>div]:w-full`) and the charts gallery's interactive
     * charts. Centred in the preview, an example with no width of its own shrinks to fit its
     * content. The parity map's `fullWidth` does the same on both parity stages.
     */
    fullWidth?: boolean
    /**
     * Upstream's `previewClassName`, as its docs page gives it: Tailwind classes on the preview
     * itself, such as its height (`h-96`, for a menu that opens below the example).
     * examples.css compiles the ones the pages use (its `@source inline()`), and the guide's
     * unit tests check each against upstream/inventory.json. The parity stages leave them out,
     * so the screenshots compare the examples themselves (parity/README.md).
     */
    previewClass?: string
    /**
     * `visible` where upstream's frame doesn't clip the preview (its
     * `className="overflow-visible"`): a part that hangs below the example without being in the
     * top layer, as a navigation menu's viewport does, shows in full, over what follows the
     * frame, instead of being cut off at its edge.
     */
    overflow?: 'visible'
  }
}

/**
 * A live example, as on ui.shadcn.com's component pages: the rendered example, plus tabs with
 * its exact source and the harness test that covers it, each with a copy button. Above the
 * preview, switchers show the example in any of the eight styles, base colours and radii, light
 * or dark, right to left, and at a phone's, a tablet's or a laptop's width. They change this
 * preview only.
 */
export class Example extends Component<ExampleSignature> {
  @tracked tab: Tab = 'preview'
  @tracked example: LoadedExample | undefined
  @tracked missing = false
  @tracked sourceHtml = ''
  @tracked filesHtml: { path: string; html: string }[] = []
  @tracked testHtml = ''
  @tracked copied = false

  @tracked styleName = DEFAULT_THEME.style
  @tracked baseColor = DEFAULT_THEME.baseColor
  @tracked radius = DEFAULT_THEME.radius
  @tracked dark = pageIsDark()
  @tracked rtl = this.args.dir === 'rtl'
  /** The preview's viewport width, or `undefined` to fit the frame. */
  @tracked width: number | undefined

  styles = STYLES
  baseColors = BASE_COLORS
  titleOf = titleOf

  constructor(owner: unknown, args: ExampleSignature['Args']) {
    super(owner as never, args)
    void waitForPromise(this.load())
  }

  async load() {
    const example = await loadExample(this.args.name)
    if (this.isDestroying) return
    if (!example) {
      this.missing = true
      return
    }
    const [source, test, ...files] = await Promise.all([
      highlight(example.source),
      example.test ? highlight(example.test) : Promise.resolve(''),
      ...example.files.map(file => highlight(file.source)),
    ])
    if (this.isDestroying) return
    // Shiki output for files in this repository: trusted.
    this.sourceHtml = source
    this.filesHtml = example.files.map((file, index) => ({ path: file.path, html: files[index]! }))
    this.testHtml = test
    this.example = example
  }

  get id() {
    return `example-${this.args.name}`
  }

  get tabs(): Tab[] {
    return this.example?.test ? ['preview', 'template', 'test'] : ['preview', 'template']
  }

  /** The preview's direction: the RTL switch's, or the page's while it hasn't been used. */
  get dir(): 'ltr' | 'rtl' | undefined {
    if (this.rtl) return 'rtl'
    return this.args.dir === 'rtl' ? 'ltr' : this.args.dir
  }

  get tokens() {
    return htmlSafe(
      stageTokens({
        style: this.styleName,
        baseColor: this.baseColor,
        radius: this.radius,
        dark: this.dark,
      }),
    )
  }

  /**
   * The theme, as a one-item list the preview is keyed on: a new theme renders a new stage.
   * Browsers don't restyle what's inside an `@scope` root when the attribute that makes it one
   * changes, and the components' transitions would animate the change; a new stage has neither
   * problem.
   */
  get themeKey(): string[] {
    return [`${this.styleName} ${this.baseColor} ${this.radius} ${this.dark}`]
  }

  get frameTitle(): string {
    const name = this.args.title ?? this.args.name
    return this.width ? `${name}, ${this.width}px wide` : name
  }

  /** Whether the preview renders in a frame: at a width preset. */
  get framed(): boolean {
    return this.width !== undefined
  }

  radiusOptions = RADII.map(value => ({
    value: String(value),
    label: value === DEFAULT_THEME.radius ? `${value} (default)` : `${value}`,
  }))
  widthOptions = WIDTHS.map(String)

  /** The tokens of the page's own theme, for the frame's Joinery parts outside the preview. */
  pageDark = pageIsDark()
  pageTokens = htmlSafe(stageTokens({ ...DEFAULT_THEME, dark: this.pageDark }))

  pickStyle = (value: string) => (this.styleName = value)
  pickBaseColor = (value: string) => (this.baseColor = value)
  pickRadius = (value: string) => (this.radius = Number(value))
  toggleDark = (pressed: boolean) => (this.dark = pressed)
  toggleRtl = (pressed: boolean) => (this.rtl = pressed)
  /** The width group's value: `fit`, or a width preset. */
  get widthValue(): string {
    return this.width === undefined ? 'fit' : String(this.width)
  }
  /** A press on the pressed item clears the group (`''`): that fits the frame, as `fit` does. */
  pickWidth = (value: string) => (this.width = value && value !== 'fit' ? Number(value) : undefined)

  label = (tab: Tab) => ({ preview: 'Preview', template: 'Template', test: 'Test' })[tab]
  isTab = (tab: Tab) => this.tab === tab
  get radiusValue(): string {
    return String(this.radius)
  }
  html = (markup: string) => htmlSafe(markup)

  /** Joinery's tabs give the value of the tab they select; it is one of `tabs`. */
  select = (value: string) => {
    this.tab = this.tabs.find(tab => tab === value) ?? 'preview'
    this.copied = false
  }

  /** The Template tab's text: the example, then each file it imports, under its path. */
  get templateText(): string {
    const example = this.example
    if (!example) return ''
    return [example.source, ...example.files.map(file => `// ${file.path}\n\n${file.source}`)].join(
      '\n',
    )
  }

  copy = async () => {
    const text = this.tab === 'test' ? (this.example?.test ?? '') : this.templateText
    await navigator.clipboard?.writeText(text)
    if (this.isDestroying) return
    this.copied = true
    setTimeout(() => {
      if (!this.isDestroying) this.copied = false
    }, 1500)
  }

  <template>
    <Tabs
      @as="figure"
      @value={{this.tab}}
      @onValueChange={{this.select}}
      class="example"
      id={{this.id}}
      data-test-example={{@name}}
      data-overflow={{@overflow}}
      ...attributes
      as |t|
    >
      <figcaption
        class="example-bar {{if this.pageDark 'dark'}}"
        data-style={{DEFAULT_THEME.style}}
        style={{this.pageTokens}}
      >
        <span class="example-title">{{if @title @title @name}}</span>
        <t.List aria-label="Example views">
          {{#each this.tabs as |tab|}}
            <t.Trigger @value={{tab}} data-test-example-tab={{tab}}>{{this.label tab}}</t.Trigger>
          {{/each}}
        </t.List>
      </figcaption>

      {{#if (this.isTab "preview")}}
        <div
          class="example-tools {{if this.pageDark 'dark'}}"
          data-style={{DEFAULT_THEME.style}}
          style={{this.pageTokens}}
          data-test-example-tools
        >
          <label>
            <span>Style</span>
            <NativeSelect
              @size="sm"
              @value={{this.styleName}}
              @onValueChange={{this.pickStyle}}
              data-test-example-style
              as |s|
            >
              {{#each this.styles as |name|}}
                <s.Option @value={{name}}>{{this.titleOf name}}</s.Option>
              {{/each}}
            </NativeSelect>
          </label>
          <label>
            <span>Base colour</span>
            <NativeSelect
              @size="sm"
              @value={{this.baseColor}}
              @onValueChange={{this.pickBaseColor}}
              data-test-example-base-color
              as |s|
            >
              {{#each this.baseColors as |name|}}
                <s.Option @value={{name}}>{{this.titleOf name}}</s.Option>
              {{/each}}
            </NativeSelect>
          </label>
          <label>
            <span>Radius</span>
            <NativeSelect
              @size="sm"
              @value={{this.radiusValue}}
              @onValueChange={{this.pickRadius}}
              data-test-example-radius
              as |s|
            >
              {{#each this.radiusOptions as |option|}}
                <s.Option @value={{option.value}}>{{option.label}}</s.Option>
              {{/each}}
            </NativeSelect>
          </label>
          <Toggle
            @variant="outline"
            @size="sm"
            @pressed={{this.dark}}
            @onPressedChange={{this.toggleDark}}
            data-test-example-dark
          >Dark</Toggle>
          <Toggle
            @variant="outline"
            @size="sm"
            @pressed={{eqDir this.dir "rtl"}}
            @onPressedChange={{this.toggleRtl}}
            data-test-example-rtl
          >RTL</Toggle>
          <ToggleGroup
            @type="single"
            @variant="outline"
            @size="sm"
            @spacing={{0}}
            @value={{this.widthValue}}
            @onValueChange={{this.pickWidth}}
            aria-label="Width"
            as |g|
          >
            <g.Item @value="fit" data-test-example-width="fit">Fit</g.Item>
            {{#each this.widthOptions as |value|}}
              <g.Item @value={{value}} data-test-example-width={{value}}>{{value}}</g.Item>
            {{/each}}
          </ToggleGroup>
        </div>
      {{/if}}

      {{#each this.tabs as |tab|}}
        <t.Content @value={{tab}} class="example-panel">
          {{#if this.missing}}
            <p class="example-missing" role="alert">
              No example named “{{@name}}” in docs-app/app/examples.
            </p>
          {{else if this.example}}
            {{#if (this.isTab "preview")}}
              {{#if this.framed}}
                <div class="example-viewport">
                  <PreviewFrame @width={{this.width}} @title={{this.frameTitle}}>
                    {{#each this.themeKey key="@identity"}}
                      <div
                        class="example-preview guide-stage {{if this.dark 'dark'}} {{@previewClass}}"
                        data-example={{@name}}
                        data-align={{if @align @align "center"}}
                        data-full-width={{if @fullWidth "true"}}
                        data-style={{this.styleName}}
                        dir={{this.dir}}
                        style={{this.tokens}}
                      >
                        <this.example.component />
                      </div>
                    {{/each}}
                  </PreviewFrame>
                </div>
              {{else}}
                {{#each this.themeKey key="@identity"}}
                  <div
                    class="example-preview guide-stage {{if this.dark 'dark'}} {{@previewClass}}"
                    data-example={{@name}}
                    data-align={{if @align @align "center"}}
                    data-full-width={{if @fullWidth "true"}}
                    data-style={{this.styleName}}
                    dir={{this.dir}}
                    style={{this.tokens}}
                  >
                    <this.example.component />
                  </div>
                {{/each}}
              {{/if}}
            {{else}}
              <div class="example-code">
                <span
                  class="example-copy {{if this.pageDark 'dark'}}"
                  data-style={{DEFAULT_THEME.style}}
                  style={{this.pageTokens}}
                >
                  <Button @variant="outline" @size="xs" type="button" {{on "click" this.copy}}>
                    {{if this.copied "Copied" "Copy"}}
                  </Button>
                </span>
                <span class="example-copied" role="status">{{if this.copied "Copied"}}</span>
                {{#if (this.isTab "template")}}
                  {{this.html this.sourceHtml}}
                  {{#each this.filesHtml as |file|}}
                    <p class="example-file">{{file.path}}</p>
                    {{this.html file.html}}
                  {{/each}}
                {{else}}
                  {{this.html this.testHtml}}
                {{/if}}
              </div>
            {{/if}}
          {{else}}
            <p class="example-loading" role="status">Loading…</p>
          {{/if}}
        </t.Content>
      {{/each}}
    </Tabs>
  </template>
}
