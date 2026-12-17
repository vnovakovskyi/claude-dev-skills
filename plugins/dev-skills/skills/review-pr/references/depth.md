# How deep to go

Step 5 of the skill sends you here. The time a review takes should follow
what can go wrong, not the number of changed lines. Pick one of three depths
after Step 4, when you know how the change works, and tell the user in one
line which one and why. When in doubt between two, take the deeper. The user
can ask for another.

## Light — the change has no logic of its own

A lockfile re-resolved inside its ranges, documentation, generated files, a
rename, configuration that changes no behavior.

- Steps 1–4 stay, kept short. The hard rules stay.
- In place of Steps 5 and 6, do the checks that fit the kind of change: what
  actually moves (compare the base and the head), the proof that it still
  installs, builds, or plans, the matching list in `checklists.md`, and the
  description's claims.
- The review file is short: the header lines, the findings, the claims, and
  what was not checked. Leave out a section that would hold nothing. A change
  with nothing to find gets a review of a few lines.

A change that looks light but moves behavior — a major version, a flag that
turns something on, a value on a request path — is not light.

## Standard

Everything else: the skill as written, in one pass by you.

## Deep — a mistake is expensive, or one pass cannot hold it

Any of these:

- many hundreds of changed lines of logic, or several services;
- an upgrade of a framework, a server, or a runtime;
- authentication, authorization, payments, or personal data;
- a change that deletes or rewrites stored data, or cannot be rolled back;
- shared code that many callers depend on.

Do one of the two, or both for the largest:

- **Split it** across subagents by area, as `subagent-brief.md` describes.
- **A second, independent pass.** When your own Steps 5–7 are done, hand the
  whole change, or its riskiest part, to one subagent that has not seen your
  findings: the brief in `subagent-brief.md`, with "Already known" holding
  only the points raised on the pull request, not yours. Then verify what it
  returns by Step 7 and merge it with your findings. A reviewer who has
  formed a view stops looking; a second reader with the same material and
  none of the conclusions finds what the first one read past.

Say in the review file which passes ran. In a later round on a deep change,
the second pass runs again when the delta is large (`later-round.md`).

## Keep the cost bounded

- At most four subagents for a split, and one second pass.
- A subagent reads by search and by range, starts no subagents of its own,
  and runs no builds (the brief says so).
- The second pass is for a deep change only. On a standard one it mostly
  repeats what you found.
