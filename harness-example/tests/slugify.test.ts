import { describe, expect, it } from 'vitest'
import { slugify } from '../src/index.js'

describe('slugify', () => {
  it('lowercases and joins the words with hyphens', () => {
    expect(slugify('Hello, World!')).toBe('hello-world')
  })

  it('drops accents', () => {
    expect(slugify('Crème brûlée')).toBe('creme-brulee')
  })

  it('trims separators at both ends', () => {
    expect(slugify('  -- Release notes --  ')).toBe('release-notes')
  })

  it('keeps digits', () => {
    expect(slugify('Top 10 of 2026')).toBe('top-10-of-2026')
  })

  it('joins with the separator from the options', () => {
    expect(slugify('Hello, World!', { separator: '_' })).toBe('hello_world')
  })
})
