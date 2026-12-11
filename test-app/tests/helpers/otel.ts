import {
  context,
  propagation,
  ROOT_CONTEXT,
  trace,
  type Context,
  type ContextManager,
  type TextMapPropagator,
} from '@opentelemetry/api'
import {
  BasicTracerProvider,
  InMemorySpanExporter,
  SimpleSpanProcessor,
  type ReadableSpan,
} from '@opentelemetry/sdk-trace-base'

/**
 * A context manager for one call stack, as the web SDK has by default. A callback that runs
 * later does not get the context.
 */
class StackContextManager implements ContextManager {
  #active: Context = ROOT_CONTEXT

  active(): Context {
    return this.#active
  }

  with<A extends unknown[], F extends (...args: A) => ReturnType<F>>(
    next: Context,
    fn: F,
    thisArg?: ThisParameterType<F>,
    ...args: A
  ): ReturnType<F> {
    const before = this.#active
    this.#active = next
    try {
      return fn.call(thisArg, ...args)
    } finally {
      this.#active = before
    }
  }

  bind<T>(_context: Context, target: T): T {
    return target
  }

  enable(): this {
    return this
  }

  disable(): this {
    this.#active = ROOT_CONTEXT
    return this
  }
}

/** Writes the W3C `traceparent` header of the active span. */
const traceparent: TextMapPropagator = {
  inject(active, carrier, setter) {
    const span = trace.getSpanContext(active)
    if (span) setter.set(carrier, 'traceparent', `00-${span.traceId}-${span.spanId}-01`)
  },
  extract: active => active,
  fields: () => ['traceparent'],
}

export interface SpanRecorder {
  /** Each finished span, in the order of its end. */
  spans(): ReadableSpan[]
  /** The names of the finished spans. */
  names(): string[]
  /** The one finished span with a name. */
  named(name: string): ReadableSpan
}

/**
 * Registers a real tracer provider that keeps each finished span in memory, for one test.
 * The provider goes away after the test.
 */
export function recordSpans(hooks: NestedHooks): SpanRecorder {
  let exporter = new InMemorySpanExporter()
  hooks.beforeEach(function () {
    exporter = new InMemorySpanExporter()
    trace.setGlobalTracerProvider(
      new BasicTracerProvider({ spanProcessors: [new SimpleSpanProcessor(exporter)] }),
    )
    propagation.setGlobalPropagator(traceparent)
    context.setGlobalContextManager(new StackContextManager())
  })
  hooks.afterEach(function () {
    trace.disable()
    propagation.disable()
    context.disable()
  })
  const spans = () => exporter.getFinishedSpans()
  const names = () => spans().map(span => span.name)
  return {
    spans,
    names,
    named(name) {
      const found = spans().filter(span => span.name === name)
      if (found.length !== 1) throw new Error(`${found.length} spans have the name "${name}"`)
      return found[0]!
    },
  }
}

/** All that the spans hold, as text. A test searches it for content that must not be there. */
export function spanText(spans: ReadableSpan[]): string {
  return JSON.stringify(
    spans.map(span => ({
      name: span.name,
      attributes: span.attributes,
      status: span.status,
      events: span.events.map(event => ({ name: event.name, attributes: event.attributes })),
    })),
  )
}
