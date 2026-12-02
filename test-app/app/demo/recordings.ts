/** A recorded model stream from `recordings/`. */
export interface Recording {
  /** The file name without `.json`. */
  name: string
  prompt: string
  chunks: readonly { at: number; text: string }[]
}

interface RecordingFile {
  prompt: string
  chunks: { at: number; text: string }[]
}

const files = import.meta.glob<RecordingFile>('../../../recordings/*.json', {
  eager: true,
  import: 'default',
})

// The dashboard goes last: the demo selects the first recording when it opens.
const ORDER = ['charts', 'signup-form', 'signup', 'grid-areas']

const rank = (name: string) => {
  const index = ORDER.indexOf(name)
  return index === -1 ? ORDER.length : index
}

/** Each recording, in the order of the list in the demo. */
export const recordings: Recording[] = Object.entries(files)
  .map(([path, file]) => ({
    name: path.replace(/^.*\/(.+)\.json$/, '$1'),
    prompt: file.prompt,
    chunks: file.chunks,
  }))
  .sort((a, b) => rank(a.name) - rank(b.name) || a.name.localeCompare(b.name))
