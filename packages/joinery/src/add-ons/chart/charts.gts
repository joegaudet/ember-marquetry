import type { TOC } from '@ember/component/template-only'
import {
  ChartContainer,
  ChartLegendContent,
  ChartTooltipContent,
  type CurveType,
} from '@ember-joinery/chart'
import type { SignatureOf } from '../../types.ts'
import type { ChartDefinitions } from './catalog.ts'
import { categoryRows, chartConfig, fillOf, seriesRows, shown } from './config.ts'

type Signature<Name extends keyof ChartDefinitions> = SignatureOf<ChartDefinitions, Name>

const curveOf = (curve?: CurveType): CurveType => curve ?? 'natural'
const stackOf = (stacked?: boolean): string | undefined => (stacked ? 'stack' : undefined)
const ringOf = (donut?: boolean): number | undefined => (donut ? 60 : undefined)

export const AreaChart: TOC<Signature<'AreaChart'>> = <template>
  <ChartContainer @config={{chartConfig @props.series}} @name={{@id}} ...attributes as |chart|>
    <chart.AreaChart @data={{seriesRows @props.data @props.xKey @props.series}} @title={{@props.title}} as |c|>
      {{#if (shown @props.grid)}}<c.CartesianGrid @vertical={{false}} />{{/if}}
      <c.XAxis @dataKey={{@props.xKey}} @tickLine={{false}} @axisLine={{false}} @tickMargin={{8}} />
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip @content={{component ChartTooltipContent}} />
      {{/if}}
      {{#if @props.legend}}<c.ChartLegend @content={{component ChartLegendContent}} />{{/if}}
      {{#each @props.series as |series|}}
        <c.Area
          @dataKey={{series.key}}
          @type={{curveOf @props.curve}}
          @fill={{fillOf series.key}}
          @fillOpacity={{0.4}}
          @stroke={{fillOf series.key}}
          @stackId={{stackOf @props.stacked}}
        />
      {{/each}}
    </chart.AreaChart>
  </ChartContainer>
</template>

export const BarChart: TOC<Signature<'BarChart'>> = <template>
  <ChartContainer @config={{chartConfig @props.series}} @name={{@id}} ...attributes as |chart|>
    <chart.BarChart @data={{seriesRows @props.data @props.xKey @props.series}} @title={{@props.title}} as |c|>
      {{#if (shown @props.grid)}}<c.CartesianGrid @vertical={{false}} />{{/if}}
      <c.XAxis @dataKey={{@props.xKey}} @tickLine={{false}} @axisLine={{false}} @tickMargin={{8}} />
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip @content={{component ChartTooltipContent}} />
      {{/if}}
      {{#if @props.legend}}<c.ChartLegend @content={{component ChartLegendContent}} />{{/if}}
      {{#each @props.series as |series|}}
        <c.Bar
          @dataKey={{series.key}}
          @fill={{fillOf series.key}}
          @radius={{4}}
          @stackId={{stackOf @props.stacked}}
        />
      {{/each}}
    </chart.BarChart>
  </ChartContainer>
</template>

export const LineChart: TOC<Signature<'LineChart'>> = <template>
  <ChartContainer @config={{chartConfig @props.series}} @name={{@id}} ...attributes as |chart|>
    <chart.LineChart @data={{seriesRows @props.data @props.xKey @props.series}} @title={{@props.title}} as |c|>
      {{#if (shown @props.grid)}}<c.CartesianGrid @vertical={{false}} />{{/if}}
      <c.XAxis @dataKey={{@props.xKey}} @tickLine={{false}} @axisLine={{false}} @tickMargin={{8}} />
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip @content={{component ChartTooltipContent}} />
      {{/if}}
      {{#if @props.legend}}<c.ChartLegend @content={{component ChartLegendContent}} />{{/if}}
      {{#each @props.series as |series|}}
        <c.Line
          @dataKey={{series.key}}
          @type={{curveOf @props.curve}}
          @stroke={{fillOf series.key}}
          @strokeWidth={{2}}
          @dot={{false}}
        />
      {{/each}}
    </chart.LineChart>
  </ChartContainer>
</template>

export const RadarChart: TOC<Signature<'RadarChart'>> = <template>
  <ChartContainer @config={{chartConfig @props.series}} @name={{@id}} ...attributes as |chart|>
    <chart.RadarChart @data={{seriesRows @props.data @props.angleKey @props.series}} @title={{@props.title}} as |c|>
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip @content={{component ChartTooltipContent}} />
      {{/if}}
      {{#if @props.legend}}<c.ChartLegend @content={{component ChartLegendContent}} />{{/if}}
      <c.PolarAngleAxis @dataKey={{@props.angleKey}} />
      <c.PolarGrid />
      {{#each @props.series as |series|}}
        <c.Radar @dataKey={{series.key}} @fill={{fillOf series.key}} @fillOpacity={{0.6}} />
      {{/each}}
    </chart.RadarChart>
  </ChartContainer>
</template>

export const PieChart: TOC<Signature<'PieChart'>> = <template>
  <ChartContainer
    @config={{chartConfig @props.categories}}
    @name={{@id}}
    ...attributes
    as |chart|
  >
    <chart.PieChart @title={{@props.title}} as |c|>
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip
          @content={{component ChartTooltipContent hideLabel=true nameKey=@props.nameKey}}
        />
      {{/if}}
      <c.Pie
        @data={{categoryRows @props.data @props.nameKey @props.valueKey @props.categories}}
        @dataKey={{@props.valueKey}}
        @nameKey={{@props.nameKey}}
        @innerRadius={{ringOf @props.donut}}
      />
      {{#if @props.legend}}
        <c.ChartLegend @content={{component ChartLegendContent nameKey=@props.nameKey}} />
      {{/if}}
    </chart.PieChart>
  </ChartContainer>
</template>

export const RadialChart: TOC<Signature<'RadialChart'>> = <template>
  <ChartContainer
    @config={{chartConfig @props.categories}}
    @name={{@id}}
    ...attributes
    as |chart|
  >
    <chart.RadialBarChart
      @data={{categoryRows @props.data @props.nameKey @props.valueKey @props.categories}}
      @title={{@props.title}}
      @innerRadius={{30}}
      @outerRadius={{110}}
      as |c|
    >
      {{#if (shown @props.tooltip)}}
        <c.ChartTooltip
          @content={{component ChartTooltipContent hideLabel=true nameKey=@props.nameKey}}
        />
      {{/if}}
      <c.RadialBar @dataKey={{@props.valueKey}} @background={{true}} />
      {{#if @props.legend}}
        <c.ChartLegend @content={{component ChartLegendContent nameKey=@props.nameKey}} />
      {{/if}}
    </chart.RadialBarChart>
  </ChartContainer>
</template>
