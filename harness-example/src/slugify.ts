export type SlugifyOptions = {
  /** The text between the words of the slug. */
  separator?: string
}

/** Turns a title into a lowercase URL slug: 'Hello, World!' becomes 'hello-world'. */
export const slugify = (title: string, options: SlugifyOptions = {}): string => {
  const separator = options.separator ?? '-'
  return title
    .normalize('NFKD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((word) => word.length > 0)
    .join(separator)
}
