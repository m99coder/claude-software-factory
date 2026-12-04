# example-slugify

A small TypeScript library that turns a title into a URL slug. It exists to try the factory: the project is complete, with a harness in `.factory/` and a ticket in `tickets/`.

```ts
import { slugify } from 'example-slugify'

slugify('Hello, World!') // 'hello-world'
slugify('Crème brûlée') // 'creme-brulee'
slugify('Hello, World!', { separator: '_' }) // 'hello_world'
```

## API

`slugify(title, options?)` returns the slug of `title`: lowercase, without accents, with every run of other characters replaced by the separator and none at either end.

| Option | Default | Purpose |
| --- | --- | --- |
| `separator` | `-` | the text between the words of the slug |

## Develop

```bash
pnpm install --frozen-lockfile
```

```bash
sh .factory/checks.sh
```
