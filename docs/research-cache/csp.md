---
topic: csp
checked: 2026-12-28
stability: volatile
sources:
  - https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/img-src
  - https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy
---

## Does `img-src 'self'` block every remote image a Markdown answer could load, and which other directives matter?

- `img-src` "specifies valid sources of images and favicons"; without it
  `default-src` applies. `'self'` = same origin as the document (secure upgrades
  allowed). So a remote `<img>` is blocked.
- `media-src`: `<audio>`, `<video>`, `<track>`. `connect-src`: URLs loaded by
  script interfaces. `font-src`: `@font-face`. `frame-src`, `object-src` for
  embeds. `default-src` is the fallback for all fetch directives, so
  `default-src 'self'` covers the unlisted ones (inferred from that definition).
- Navigation directives listed are only `form-action` and `frame-ancestors`.
  Inferred: a link the user clicks still sends its URL to the remote host.
- DNS or resource prefetching has been shown to leak despite CSP (ASIACCS 2016
  paper, search result, not opened).
- Inferred: a same-origin endpoint that fetches or forwards an arbitrary URL
  (image proxy) stays allowed by `'self'`.

## Not found
- The MDN pages read do not say that CSS `background-image` falls under
  `img-src`. It does in the CSP specification as known from model knowledge,
  which was not checked here.
- What `'self'` does with `data:` URLs: not stated on the pages read.
