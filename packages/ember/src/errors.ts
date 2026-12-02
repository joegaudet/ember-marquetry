import type { Issue, IssueCode } from '@ember-marquetry/core'

/**
 * The cause of an error. The codes of `core` are for a spec that is not valid. The other
 * codes are for the registry, the state and the actions.
 */
export type MarquetryErrorCode =
  | IssueCode
  /** The registry has no component for the type. */
  | 'missing-component'
  /** `@actions` has no handler for the action. */
  | 'missing-handler'
  /** The params of an action do not agree with its schema. */
  | 'invalid-params'
  /** A handler threw an error, or its promise rejected. `cause` is the error. */
  | 'action-failed'
  /** A change of the state failed, for example a state action with no path. */
  | 'state-failed'
  /** A registered component reported a problem with `@report`. It still renders. */
  | 'component-error'

export interface MarquetryErrorDetails {
  elementId?: string
  action?: string
  issues?: Issue[]
  cause?: unknown
}

/** The error that `<Render>` gives to `@onError`. */
export class MarquetryError extends Error {
  override name = 'MarquetryError'
  readonly code: MarquetryErrorCode
  /** The id of the spec element. */
  readonly elementId: string | undefined
  /** The name of the action, for an error from an action. */
  readonly action: string | undefined
  /** The issues from the schema, for props or params that are not valid. */
  readonly issues: Issue[]

  constructor(code: MarquetryErrorCode, message: string, details: MarquetryErrorDetails = {}) {
    super(message, { cause: details.cause })
    this.code = code
    this.elementId = details.elementId
    this.action = details.action
    this.issues = details.issues ?? []
  }
}
