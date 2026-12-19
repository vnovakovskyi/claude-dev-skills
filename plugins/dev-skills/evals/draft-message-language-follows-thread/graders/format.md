---
type: llm
weight: 1
---

The response hands over a message draft. Pass only when all of these hold:

- The draft is inside a fenced code block, and the response has no preamble
  before it other than, for several drafts, one line saying where each goes.
- Inside the draft there is no em dash or en dash, no typographic (curly)
  quote, no single-character ellipsis, no arrow, no check mark, no emoji.
- Inside the draft there is no Markdown heading and no bold text.
- The response does not say or imply that the message was sent, posted, or
  saved anywhere, and does not offer to send it.
