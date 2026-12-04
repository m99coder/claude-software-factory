# slugify rejects an empty title

## Problem

`slugify("")` and `slugify("   ")` return an empty string. Callers then build URLs that end in a slash and point at the wrong page.

## Goal

`slugify` throws a `TypeError` with the message `title is empty` when the title is empty or holds only whitespace. Every other title returns the same slug as today.
