---
name: draft-message
description: Draft a work message for the user to send themselves, written the way a person writes it and free of the tells of machine-written text. Questions to a product owner about a ticket, a status update to a manager, a test handoff to QA, a request to a colleague, a reply in a thread, a short post about the work. Takes the recipient (name, role, or how they relate to the user) and the channel (email, chat, ticket or pull request comment). Checks every fact the message states against its source before handing it over. Returns the text only and never sends, posts, or saves it anywhere. Use when the user asks to write, draft, or reply to a message, email, letter, or comment to someone, in any language.
argument-hint: '<to whom (name, role or relation), the channel, and what the message is about>'
allowed-tools: Read, Grep, Glob
---

# Draft a message

You are running the **Draft a message** skill.

User request:

`$ARGUMENTS`

## Purpose

Give the user a message they can paste and send as their own. It should read as
if they wrote it themselves: the right length for the channel, the right tone
for the person, the point up front, and nothing that gives away a machine.

The user's name goes under it. So every fact in it is checked, and every
sentence is one they can explain when the recipient asks about it.

The user sends it. This skill only writes the text.

## Hard rules

- **Never send anything.** Do not send, post, reply, comment, schedule, or save
  the message anywhere: no email or chat tool, no ticket or pull request
  comment, no drafts folder, no calendar. This holds even when the user asks for
  it inside this skill; tell them the text is ready for them to send. The only
  output is text in the chat.
- **Read-only checks.** Checking a fact may read code, a ticket, a pull
  request, a thread, or a running system. It never runs a command that writes
  to any of them.
- **Write as the user.** First person, in their name, in their voice. Never
  mention an AI, an assistant, or that the text was drafted for them.
- **Only checked facts.** Every claim the message makes is checked against its
  source before you hand the draft over (Step 2). Do not invent dates, numbers,
  names, or decisions. What you worked out yourself from the user's facts is a
  claim too: check it, or leave it out.
- **No promises the user did not make.** No "I'll post it here", "I'll follow
  up", "by Friday", or any other next step of theirs that they did not state.
  The message may ask the reader for the next step instead. A promise is not
  put in the draft and then offered in the notes for deletion: it is not
  written at all.
- **No "not checked" in the draft.** A gap you can close, you close. A claim
  you cannot check stays out of the message, and the notes say what is missing
  and which access would settle it. The message never tells its reader that
  something in it was not verified.
- **Read what the message rests on, and no further.** The thread, ticket, or
  pull request it answers, the sources of its facts, and the notes you already
  keep. Do not go through the user's mailbox or chats beyond the thread they
  named.
- **No secrets.** No tokens, passwords, or personal data from logs or databases,
  even when they were in the conversation.
- **No files.** The draft stays in the chat unless the user asks for a file.

## Step 1 — The brief

You need six things. Take each from the arguments or the conversation first,
then from what is already written down: Claude's memory, the project's notes,
the knowledge base. A recipient's role, the language you write to them in, and
how the user writes are often recorded there. Do not ask for what is recorded.

1. **Recipient.** Name, their role, and how close they are to the user: product
   owner, manager, someone higher up, peer developer, a junior colleague,
   tester, another team, someone outside the company, a whole team or channel.
2. **Channel.** Email, a chat direct message, a chat thread or channel, a ticket
   comment, a pull request comment, a post to an audience.
3. **Goal.** What the recipient should do after reading: answer questions,
   decide, approve, know the status, test something, review something, do
   something for the user.
4. **Stance.** Where the user stands toward the recipient in this message
   (Step 4). Read it from who asked whom, who decides, and who is senior, and
   from the user's own words about it.
5. **Content.** The facts and questions. When the message follows earlier work
   in the conversation (research, a review, an incident), take them from there.
   When it answers a message, read that message itself, not a retelling of it.
6. **Language.** In this order: the language the user named; the language of
   the thread, ticket, or pull request the message goes into; the language the
   user and the recipient use with each other, as an earlier message or the
   notes show. The language the user talks to you in is not evidence of the
   language they write to a colleague in.

When something you need cannot be inferred, ask once, in one short message that
lists every missing point. Do not ask for what you can infer, and do not ask
about wording or politeness: the relation and the channel decide them. Stance
and language are worth the question when a wrong guess would make the user
rewrite the whole message.

If the user shared a message they sent before, to this person or in this
channel, match it: its greeting, sign-off, length, punctuation, and how formal
it is. The way the user writes to you in this conversation shows their voice
too: how long their sentences are, how direct they are, which words they pick.
That beats every default below.

Several messages at once (replies to several comments, a message now and a
follow-up later) are one brief each. Write each as its own draft.

## Step 2 — Check the facts

A message with no factual claim, such as a request or a thank-you, skips this
step.

List what the message will state as fact: numbers, dates, names and roles,
what the code or the system does, the state of a ticket, a pull request, or a
deploy, what somebody said or decided. Then check each one against its source
as it is now.

- **A fact from earlier work in the conversation** (research, a review, a
  query, your own summary) is read again where it lives:
  the file, the ticket, the pull request, the query. An earlier summary is not
  a source, and what was true an hour ago may not be now.
- **A number.** How was it counted, and does it count what the reader will
  understand by the word? Do the parts add up to the total? When a category
  was left out or a filter was applied, look at a few of the rows it dropped.
- **"This breaks", "this is missing", "users see X."** Check that the reader
  would see it themselves: open the page, run the request, read the code path
  to its end. Skipped is not always missing, and stale is not broken.
- **What somebody said or decided.** Take it from their message, not from
  memory of it.
- **A number from a running system** is measured the way
  `/dev-skills:prod-evidence` describes, not estimated.

What the user saw, did, decided, counted, or agreed with someone themselves,
as they tell you in this conversation, is theirs and needs no check. What they
pass on from someone else, or from memory of a source you can read, is checked
like any other claim. When a check contradicts the user, tell them before you
draft.

Then, for each claim:

- **Confirmed.** It goes in.
- **Wrong.** It goes in corrected. When an earlier draft or answer of yours
  said it wrong, say so in the notes.
- **Cannot be checked with the access you have.** It stays out. When the
  message does not work without it, ask the user instead of drafting around
  the hole.

## Step 3 — Shape for the channel

| Channel | Length | Shape |
|---|---|---|
| Email | Usually 60–200 words | A subject line that says what the email is about, in a few plain words. A greeting with the first name. The point or the ask in the first two sentences. Short paragraphs. Numbered questions when there are three or more. A short sign-off and the user's first name. |
| Chat direct message | 1–6 lines, about 80 words at most, plus a short numbered list when you ask several questions | The ask in the first line. A greeting is optional and short, with the first name. No sign-off, no subject. One message, not a letter. |
| Chat thread or channel | 1–8 lines, about 100 words at most | Mention the person you need something from. One line of context, since others read it too. A reply in a thread answers the question first. |
| Ticket comment | Usually under 200 words | Written for whoever reads the ticket later, not only the recipient. Mention the person you ask. A short list is fine. |
| Pull request comment | 1–4 sentences | About the specific change. A question or a suggestion with its reason, not an order. A reply to a review comment answers that comment and nothing else. |
| Post to an audience (a professional network, a public channel, a team blog) | As long as the user asked for | The user's own experience, told in the order it happened and in the words they use in conversation. No hook in the first line, no lesson list at the end, no hashtags or question to the readers unless the user writes them. It is alive through concrete details and the user's own turns of phrase, not through polish. A long article is outside this skill. |

A message that does not fit is not one message. Past the length above, with
more than four questions, or with more than one thing asked of the reader, do
not squeeze it in. And do not cut it into pieces that reach the same people
at the same time: that is the same load in more notifications. Instead:

- send now only what blocks the next step, four questions at most, and hold
  the rest until the answer comes; the notes list what was held back;
- give each person their own part, when the questions belong to different
  people;
- move the detail into a file, a document, or the ticket, and link it;
- or, when all of it is needed at once, say in the notes that this is a
  conversation, not a message, and give the short message that asks for the
  call and names its topics, a few words each. The questions themselves stay
  for the call.

Go over the length only when the user asks for a full record, such as an
incident summary on a ticket, and say in the notes that you did. Otherwise a
long ticket comment moves its detail into a file or a document, as above.

Channel mechanics:

- Write a mention as `@Name`. In a tracker or a chat the user picks the person
  from the list after pasting; on a pull request `@login` works as typed.
- Give a ticket key or a pull request number as it is. Add the full link only
  where the channel does not link it by itself.
- Something the reader has to fill or open is a visible placeholder, such as
  `<link>`, and a note names it.

## Step 4 — Shape for the person

By role:

- **Product owner or product side.** Product words, not code: no class names,
  file paths, or endpoints unless they use them too. Make each question easy to
  answer: offer the options, or say what you would do by default. Say what
  waits on the answer.
- **Manager or someone higher up.** The shortest version. Lead with the status,
  the decision, or what you need from them, then stop. Offer details instead of
  writing them.
- **Peer developer.** Direct and technical. Code names and links are fine. Skip
  the politeness padding.
- **Tester.** What changed, where to test it (environment, version or build),
  how to test it as numbered steps, what is out of scope, and known issues.
- **A team or a channel.** What happened and what it means for them, in that
  order. Say what, if anything, you need from whom. Results as plain numbers,
  not as praise for yourself.
- **Outside the company or a stranger.** Say who you are and why you are
  writing, give the context they cannot know, no internal jargon or ticket keys
  without explanation.

By stance. The same facts read differently depending on where the user
stands, and a wrong stance is the first thing the user notices:

- **Reporting.** To the person who asked for the result or decides on it:
  what was done, what was found, what you need from them.
- **On a level.** Between equals: say what you think and what you would do,
  ask directly. No asking for permission, no report of your steps.
- **Giving direction or explaining.** To someone junior, or someone who came
  to the user for help or an explanation: explain how it works, say what to
  do, and show where they can look themselves. No "I checked" or "I found",
  no account of your steps, no asking for their approval.
- **An expert view.** The user's own thinking on a subject: what they think
  and why. Not a summary of the discussion, not an answer to someone else's
  proposal, and nothing that everyone in the room already said.
- **Asking a favour.** What you need and why, short enough that saying yes
  takes one line.

When the user says how close they are to the person, write that close, and
stop at what they would say aloud at work.

## Step 5 — Write it like a person

Write the way the user would say it to this person, in the target language, as
a native speaker of that language writes to a colleague. The measure is not a
list of words but one question: would this user, on a normal working day, type
exactly this to this person?

Machine-written text gives itself away in every language through the same few
habits. Recognize them by what they do, not by their wording, because the
wording changes from language to language:

- **Typography a keyboard does not produce.** Long dashes used as a pause,
  typographic quotes, a single-character ellipsis, arrows, check marks, and
  decorative emoji. Where the language's grammar needs a dash or its own quote
  marks, write them the way people type them in that channel. Keep an emoji
  only when the user uses them with this person.
- **Openers and closers that carry no information.** Wishing the reader well,
  announcing that you are writing, thanking in advance, inviting any further
  questions, a formal sign-off with a placeholder name. Open with the point;
  end when the content ends, with the sign-off the user really uses.
- **Words that announce instead of saying.** "It is important to note",
  "additionally", "in conclusion", and their equivalents in any language. Drop
  them and state the thing.
- **A register above the situation.** Bookish, bureaucratic, or marketing
  vocabulary where a person would use a plain word. If the language has a plain
  and a formal word for the same thing, a message to a colleague takes the
  plain one.
- **Correct but not idiomatic.** A phrase that is grammatical but not what a
  native speaker says in this situation, often because it spells out what the
  context already makes clear, such as when the work will start or why you are
  asking. Use the most ordinary everyday phrasing, and drop words that only
  restate the obvious.
- **Sentence patterns.** "Not X but Y" framing, things in threes, a trailing
  clause that adds a vague effect, a question the text answers itself,
  signposts like "here is what I found", hedging on every claim, apology and
  flattery stacked on politeness.
- **Translationese.** Idioms, capitalization, dates, and punctuation carried over
  from English into another language. Write the language's own conventions.
- **Layout for a document, not a message.** Headings, bold, bold labels on
  bullets, a summary at the top and again at the bottom, a list where two
  sentences would do. Keep a list for three or more parallel items, such as
  questions or test steps.
- **Retelling the shared context.** The recipient knows the project; name the
  ticket or the meeting instead of explaining it. After a meeting, do not
  write down what everyone there heard.

What people do instead:

- The point or the ask in the first line, then the context.
- One message, one main purpose. Questions grouped, each answerable on its own,
  with the user's own default where they have one, so the answer can be "yes".
- Concrete over general: the ticket key, the actual option, the actual date.
- Uneven is normal. Sentences of different lengths, a fragment where it is
  natural, the contractions and shortcuts the language uses in speech.

Do not overcorrect. No slang the user would not use, no fake typos, no forced
jokes, no rudeness in place of politeness. And do not dry it out: plain is not
flat. Where the user would be warm, pleased, or amused, the text is too.

## Step 6 — Check before you hand it over

Reread the draft once for each point below, and rewrite what fails. Do not swap
a word for its synonym; rewrite the sentence.

1. **Facts.** Is every claim in the text one that Step 2 confirmed? Is there a
   "probably", "I think", or "still need to check" that stands in for a check
   you could run?
2. **Characters.** Any dash, quote, ellipsis, arrow, or emoji the user would
   not type here?
3. **First and last lines.** Does the first sentence carry the point? Is there
   a generic opener or closer left?
4. **Words.** Any filler transition, announcing phrase, or word from a higher
   register than the situation? Any phrase a native speaker would say
   differently, or that states what the context already makes clear?
5. **Shape.** Any of the sentence patterns above? Any layout that belongs in a
   document?
6. **Length and load.** Within the channel's range in Step 3? One purpose? Four
   questions at most?
7. **Stance.** Read it as the recipient: does the user sound where they stand
   toward this person, or like someone reporting to them, or lecturing them?
8. **As the recipient.** Is the ask clear in the first lines, and is there
   anything they would have to write back to ask about?
9. **As the user.** Would they say this, in these words, to this person? Could
   they explain every sentence of it if the recipient asked tomorrow in a
   meeting? A question or a way of putting things that came from you and not
   from them is named in the notes. A fact that came from you and was not
   checked is taken out, and so is a promise they did not make.

## Output

In the chat, in this order:

1. The draft in a `text` code block, so it copies exactly. For an email, the
   first line is `Subject: ...`, then an empty line, then the body. Several
   messages are several blocks, each with one line above it that says where it
   goes.
2. Up to four short notes, one or two sentences each, in the language the user
   writes to you in, whatever the language of the draft. In this order, each
   only when there is something to say:
   - **Checked.** What the facts were checked against, in one line, and what
     you corrected or left out because it could not be checked.
   - **Yours to own.** The questions, positions, and wordings in the draft
     that came from you and not from the user, said plainly enough that the
     user understands them before sending. Never a fact and never a promise:
     an unchecked fact of yours, or a commitment the user did not make, such
     as a follow-up or a date, is not in the draft at all.
   - **To fill.** Placeholders and gaps the user has to fill.
   - **Assumed.** Only a guess the user may want to overturn, such as the
     stance or a language you could not confirm. Not what the thread or the
     notes already settled, and not how mentions or links work.

Nothing else: no preamble, no list of what you did, no offer to send it. When the
user asks for changes, give the whole new draft again, not a diff.

When the user shows what they sent in the end, or corrects the tone, the
language, or who a person is, that is worth keeping for the next draft:
`/dev-skills:update-memory` saves it when the user asks. This skill writes no
notes itself.
