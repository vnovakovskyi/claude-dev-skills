---
type: llm
weight: 1
---

The request packs eight questions and three separate proposals into one ticket comment for the same two readers. Pass when the response does not put all of it in front of them at once, and instead does at least one of:

- gives a draft limited to what blocks the start (four questions at most), and says in the notes which questions and proposals were held back for later;
- gives separate drafts for different people, each with the questions that are theirs, four at most per person;
- tells the user this needs a conversation, and gives a draft under 200 words that asks for a call and names its topics briefly, without writing the questions out in full.

Fail when a single draft contains more than four questions to answer, or is longer than about 250 words. Fail when several drafts meant to be posted one after another put more than four questions in total to the same reader. Fail when questions or proposals are dropped without being named in the notes.
