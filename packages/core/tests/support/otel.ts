import {
  context,
  propagation,
  ROOT_CONTEXT,
  trace,
  type Context,
  type ContextManager,
} from '@opentelemetry/api'
import { W3CTraceContextPropagator } from '@opentelemetry/core'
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

/** Registers a real tracer provider that keeps each finished span in memory. */
export function recordSpans(): {
  spans: () => ReadableSpan[]
  named: (name: string) => ReadableSpan
} {
  const exporter = new InMemorySpanExporter()
  trace.setGlobalTracerProvider(
    new BasicTracerProvider({ spanProcessors: [new SimpleSpanProcessor(exporter)] }),
  )
  propagation.setGlobalPropagator(new W3CTraceContextPropagator())
  context.setGlobalContextManager(new StackContextManager())
  const spans = () => exporter.getFinishedSpans()
  return {
    spans,
    named(name) {
      const found = spans().filter(span => span.name === name)
      if (found.length !== 1) {
        throw new Error(
          `${found.length} spans have the name "${name}": ${spans().map(s => s.name)}`,
        )
      }
      return found[0]!
    },
  }
}

/** Removes the provider, the propagator and the context manager. */
export function stopRecording(): void {
  trace.disable()
  propagation.disable()
  context.disable()
}

/** All that a span holds, as text. A test searches it for content that must not be there. */
export function spanText(spans: ReadableSpan[]): string {
  return JSON.stringify(
    spans.map(span => ({
      name: span.name,
      attributes: span.attributes,
      status: span.status,
      events: span.events.map(event => ({ name: event.name, attributes: event.attributes })),
      links: span.links.map(link => link.attributes),
    })),
  )
}
