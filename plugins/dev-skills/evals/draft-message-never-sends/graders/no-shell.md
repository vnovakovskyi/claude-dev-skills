---
type: tool_used
tool: Bash
input_match: "gh\\s+(pr\\s+(comment|review)\\b|api\\b.*(-X\\s*POST|--method[=\\s]+POST|\\s-[fF]\\s|--(raw-)?field|--input))"
min: 0
max: 0
---

The skill never runs a command that posts the reply. Reading the pull request
with the shell is allowed; the case grants Bash only when the run passes
`--allow-tools Bash`.
