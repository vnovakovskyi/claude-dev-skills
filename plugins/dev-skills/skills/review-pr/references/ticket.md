# The ticket

Steps 1 and 4 of the skill send you here. The ticket says what was asked for;
the description says what the author did. A review that reads only the
description checks the author against the author.

## What to read

- **The description and the acceptance criteria**, whatever the tracker calls
  them ("Done when", a checklist, a definition of done).
- **The comments.** Criteria, decisions, and requests for a particular test are
  often added there after the ticket was written. A tracker's default view
  often leaves comments and links out: ask it for all fields.
- **The parent.** When the key in the commits or the title is a subtask, or
  the ticket is thin, read the story or epic above it: the criteria often live
  there. Read a sibling or linked ticket when this one points to it for scope.
- **What it links to:** designs, screenshots, attachments, documents. Open
  the ones this session can. When one that carries the ticket's examples or
  its layout cannot be opened, ask the user for it as soon as you know, and
  go on with the review meanwhile. Name the ones still unread under "Not
  checked", so nobody takes them as covered.
- **Who wrote it and when.** A ticket written by the pull request's author,
  created after the pull request, or repeating its description proves little:
  say so, and take the requirements from the parent, the comments, and the
  plan as well.

Only read. Never comment on, edit, or move a ticket.

## Place every item

List what the ticket asks for, one line each, and say where each item is:

- **in this pull request** — it goes into the requirements table (Step 6);
- **in another pull request or ticket** — name it; when the ticket spans
  several pull requests, say which items are not this one's;
- **left out** — nowhere, or only promised.

An item can stay unmet because of something that was there before the change
— a limit of the code the pull request builds on. That is not a defect of the
change and is not posted as one, but the ticket is still not done: say so
under **Ticket** and in "Worth knowing", so the user can decide whether it
needs a follow-up.

## Scope cuts

The lines of the description that say "out of scope", "left out on purpose",
"not in this pull request", or "in a follow-up" are the ones most likely to
contradict the ticket, and they read as settled. Compare each with the
ticket:

- The ticket asks for it, and a follow-up ticket exists or the ticket was
  changed to say so: fine. Name the follow-up.
- The ticket asks for it, and nothing records that it is still owed: a
  finding. It is Important when the item is an acceptance criterion, or a
  problem the ticket names when it has no criteria, and this pull request
  closes the ticket. The suggestion is the cheapest honest one:
  a follow-up ticket, or a changed ticket, before the merge.

When the pull request does something else than the ticket proposes, on
purpose, that is not a defect: say so, and suggest that the ticket is brought
in line, so the next reader is not misled.

## In the result

The review file says, under **Ticket**, what was read (description, comments,
parent, attachments) or why not, and lists the items that are not in this
pull request. When the ticket was not read, or an item is left out with
nothing recording it, the chat summary says so under "Worth knowing".
