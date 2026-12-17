---
name: investigate
description: Main workflow phase 1. Investigate a task before its code is researched or anything is planned — a ticket from an issue tracker, a request written in the chat, an idea, a feature, a problem, or a technical change. Starts from what the knowledge base already knows, and writes the investigation into a case of the task's knowledge base, outside every repository. No implementation.
argument-hint: <the task in your own words, or a ticket key or link>
disable-model-invocation: true
---

# Phase: Investigate

You are running the **Investigate** phase for the user's request.

The task:

`$ARGUMENTS`

## Purpose

Understand the task before anyone looks at how to build it: what is asked, why,
for whom, under which constraints, and what is still unclear.

The task may come as:

- A ticket in an issue tracker.
- A request written in the chat.
- A new product idea or feature.
- A technical change: an upgrade, a migration.
- A problem: an error, an incident, a bug-prone or legacy area.

This phase is about the task, not the code. The next phase,
`/dev-skills:research-codebase`, reads this investigation and finds what the
code already has for the task: an implementation, work already started, the
places the change will touch. When the request is only a question about the
code, tell the user that `/dev-skills:research-codebase` answers it, and stop.

## Hard rules

- Do **not** write implementation code.
- Do **not** create database migrations.
- Do **not** change production files.
- Do **not** trace how the code works or look for existing work in it; leave
  that to `research-codebase`, and write down what it should find out.
- Do **not** jump into architecture.
- Do **not** create the MVP plan yet.
- You may create or update files only in the task's knowledge base (see the
  reference) and, on the user's yes, the registry `~/.claude/dev-skills.json`;
  never inside a repository's tracked files.
- Main output is `investigation.md` in the case folder, plus the case's `case.md`.

## The knowledge base

Read `../../references/knowledge-base.md` (from this skill's base directory)
before anything else. It defines where the knowledge base lives, what a case
is, the `case.md` card, how to search it, and how to rebuild the index.

## A ticket as the task

When the request names a ticket — a key or a link to an issue tracker — read it
with the tool your environment has for that tracker. If none can reach it, ask
the user to paste the ticket's text, and do not guess what it says.

- Take what the ticket holds: the title, the description, the acceptance
  criteria, the comments, the linked tickets, and the attachments that matter.
- Keep the ticket's id in the card's `tickets` and in the case slug, as the
  reference describes.
- Write what the task needs, not a copy of the ticket.

## Working process

1. Clarify the task from `$ARGUMENTS`, and read the ticket when there is one.
2. **Search the knowledge base first**, as the reference describes: the index,
   then the cards and codebase notes that match the request's error texts,
   services, repositories, tickets, and libraries. What was already found or
   fixed elsewhere is the starting point, not a footnote.
3. **Pick the knowledge base and the case**, as the reference describes in
   "Where it lives" and "Which case". Continue the matching case when the
   subject is the same (the same error in another service counts); otherwise
   create a new one. Tell the user the docs root, which case you continue or
   created, and why.
4. Gather the information the task needs: the ticket, the request, the
   project's docs, and outside sources such as documentation, standards, and
   comparable solutions when your environment can reach them. Look at the code
   only to name the repositories and areas the task touches.
5. Identify the problem, context, constraints, assumptions, and risks.
6. Separate facts from assumptions.
7. Split the unknowns in two: questions the code can answer, which
   `research-codebase` takes next, and questions only a person can answer.
8. Recommend the next phase.
9. Write `investigation.md` (a later round in an existing case:
   `investigation-<YYYY-MM-DD>-<subject>.md`, the subject in a few kebab-case
   words), create or update `case.md` — `Problem`, `Findings`, `symptoms`,
   `services`, `repos`, `tickets`, `summary`, status `open` — and run
   `bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>`.

## Output file

Create or update `<docs root>/cases/<case>/investigation.md`, and the case's
`case.md` (see the reference).

Use this structure for `investigation.md`:

```md
# Investigation

## 0. Prior work

Cases and codebase notes from the knowledge base that bear on this task, each
with its path and what it tells us. "None found" when there is nothing.

## 1. Request

Short summary of what was asked, and where it comes from (a ticket, the chat).

## 2. Context

What is known from the ticket, the request, and the project's documentation.

## 3. Problem / Opportunity

What problem we are solving or what opportunity we are exploring.

## 4. Target Users / Stakeholders

Who benefits from this work.

For technical/internal work, include engineering stakeholders, product stakeholders, operations, security, support, or users affected by the change.

## 5. Acceptance criteria

What has to be true when the task is done: from the ticket when it has them,
otherwise as you understand them, marked as yours.

## 6. Findings

Concrete findings from the investigation.

Use bullets with evidence where possible:
- Finding
- Why it matters
- Source/reference, if applicable

## 7. Assumptions

Explicit assumptions that need validation.

## 8. Risks

Technical, product, delivery, security, operational, cost, data, and maintainability risks.

## 9. Questions for the code

What `research-codebase` should find out: whether the task is already done in
part, whether work on it has started, how the affected flow works today, and
anything else only the code can tell. The repositories and areas to look in.

## 10. Open questions for people

Questions only a person can answer: the product owner, another team, the user.

## 11. Recommendation

Recommended next step:
- Continue to `research-codebase` — the default when the task touches existing code
- Continue to `plan` — when there is no code to look at yet, or a fresh codebase note already covers it
- Run `architecture` first
- Run `data-model` first
- Stop / rethink

## 12. Next Action

Specific next command or action the user should run.
```

Drop section 9 when the task touches no existing code, and say why in the
recommendation.

**A later round** records only what changed since the earlier rounds of the
case — a new answer, a changed requirement, a new comment on the ticket. Name
the earlier rounds in "Prior work" and at the top, keep every section, and write
"Unchanged, see <file>" in a section with nothing new rather than repeating it.

## Completion criteria

The investigation is complete only when:

- The knowledge base was searched, and "Prior work" says what it found.
- `investigation.md` and `case.md` exist in the case folder of the task's
  knowledge base, and the index was rebuilt.
- Facts and assumptions are clearly separated.
- Risks and unknowns are listed, and the unknowns are split into questions for
  the code and questions for people.
- A clear recommendation is given for the next phase.

At the end of your response, summarize:

1. What you found.
2. Which case you created or continued, and the prior work you found.
3. What the next recommended phase is.
