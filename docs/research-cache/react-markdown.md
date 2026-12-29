---
topic: react-markdown
checked: 2026-12-28
stability: volatile
sources:
  - https://raw.githubusercontent.com/remarkjs/react-markdown/main/readme.md
  - https://raw.githubusercontent.com/remarkjs/react-markdown/main/lib/index.js
---

Current major: 10 (readme, `main`).

## How to stop images from loading, default protocols, raw HTML

- `disallowedElements={['img']}` removes the element (default `[]`, cannot be
  combined with `allowedElements`). With `unwrapDisallowed` it is replaced by its
  children; an image has none, so the alt text goes either way (inferred).
- `components` maps tag names to components, so `img` can be overridden to render
  the alt text or nothing.
- `urlTransform(url, key, node)` changes URLs; default `defaultUrlTransform`.
  A refused URL becomes `''`: the property is set, not deleted.
- `defaultUrlTransform` keeps a value with no protocol (relative, and therefore
  also `//host/x`, inferred) and the protocols `http`, `https`, `irc`, `ircs`,
  `mailto`, `xmpp`. So **remote images load by default** (inferred from that).
- "Use of `react-markdown` is secure by default" is about XSS, not about requests
  to remote hosts (inferred).
- Raw HTML is not rendered: a `raw` node becomes a text node (escaped), or is
  removed with `skipHtml` (default `false`). `rehype-raw` turns HTML rendering on.

## Not found
- No statement in the readme about data leaking through image URLs (as returned
  by the summary of the page).
