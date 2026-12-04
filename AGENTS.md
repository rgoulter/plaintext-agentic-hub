# AGENTS

Task store: Org files under `todo/`. Knowledge base: markdown under `notes/`.

This file is the agent instructions for the stack.
The human contributes to the inbox and directs interests; agents use the task Org and contribute to the knowledge base as appropriate.

## Task management

How Org is used as a todo store: [org-todo-management](https://github.com/rgoulter/org-todo-management) (read it online, or add it as a submodule).

This tree's layout, keywords, tags, and exceptions: [`todo/README.org`](todo/README.org).

Always load the helpers:

```sh
emacs --batch --load todo/setup.el --eval '(todo-help)'
```

Emacs is required. If it is missing, stop; do not invent a parallel store.

### Session start

1. `(todo-inbox)` — classify an obvious item, or leave it.
2. `(todo-next)` — this is the work.
3. If there is no NEXT, `(todo-print "TODO=\"TODO\"")` and stop or ask which items to promote. Do not start a random TODO.

When the human opens by asking what is current, run `just sitrep` for the light sitrep pass (working tree, inbox, NEXT, `[#B]` WAIT, open pull requests).
Light, not deep: gather enough context to discuss, then stop and talk.
When reporting items in chat, explain each item in natural language.
Say what it is and why it matters: what is blocked or next, and whose action it needs.
Read the item body first, and report more than a bare ID, filename, or link label.

Items go stale: the human may merge PRs or finish work out of band, so a WAIT blocker or "open PR" list can be out of date.
Treat the forge and the worktree as the source of truth.
Check the state of each pull request a reported item names, even on a light sitrep pass.
If the item is stale, update it (`todo-note`, reword the blocker) rather than working from the old text.

### Capture and mutate

- Unclassified: drop a file or directory in `todo/inbox/`. `(todo-capture TITLE BODY)` is one path, not required. No TODO keyword and no ID until classified. Do not tidy a dump while it is still raw.
- A task: `(todo-new-item REL-DIR TITLE KEYWORD TAGS BODY)` into the project or `life/` directory.
- State, notes, schedule: `(todo-set-todo ID …)`, `(todo-note ID …)`, `(todo-schedule ID …)`, `(todo-deadline ID …)`.
- Write through Org so IDs, drawers, and logging stay well-formed. `rg` is fine for a look.

Handover belongs on the item heading (`todo-note`), short, and checked in.
Not a session transcript. Not a TODO.md in a software project repo.
When a hot document cools: tasks via `todo-new-item`, durable knowledge into `notes/wiki/`, then archive the dump.

`DONE` stays in place until a sweep `git mv`s the file to `todo/archive/`.

### Concurrent editors

File-per-item is the merge unit (Org items *and* markdown notes). Two agents should not edit the same file at once; pick different NEXT items or different notes.

## Knowledge base

Markdown notes under [`notes/`](notes/).

Layout:

- `notes/wiki/` — compiled atomic notes (the garden)
- `notes/raw/` — source records; revise in place only with an in-document revision note (see `notes/raw.md`)
- `notes/.zk/` — zk notebook config (CLI/index, not the store)

Format: markdown, YAML frontmatter, slug filename, `[[wikilinks]]` to the target filename without extension. One claim per file. A fact needs a citation (`notes/raw/`, git path + rev, or URL) or an explicit "unchecked".

Read with `rg` or, from `notes/`, `zk list` (`zk list --format json`).
Do not invent a vector store.

Write:

- Prefer `zk new --title "…" wiki --print-path` so the filename and frontmatter match the notebook. A hand-written `.md` is fine if it follows the same conventions.
- Handover on a *task* stays on the Org heading (`todo-note`). Durable knowledge that should outlive the task is a wiki note.
- Do not promote a topic dump or a session transcript into `wiki/` until it is distilled.

## Working conventions

Track every change the human asks for in the Org todo tree (`todo/`).
Capture new requests loosely in `todo/inbox/` first, then triage them into atomic living items under `todo/projects/` or `todo/life/`.
Durable knowledge that should outlive a task goes in `notes/wiki/`.
Prefer several smaller, focused pull requests, with organised atomic commits.

### Align before effort; defer push and PRs

House rule. A direct request in chat is alignment; act on it.
When picking up a task from the todo tree instead, confirm the task with the human before putting in effort.
Prepare the work so it is ready to review: organised atomic commits.
Defer pushing the branch and defer opening the pull request until the human has aligned on the description.

### Prose style

Write dry technical prose in this tree: todo bodies, notes, and READMEs.
Start each sentence on its own line, wrapping long sentences at clause boundaries (semantic line breaks).
Mix short sentences with longer ones; join related facts instead of stacking declarations.
State what something is, or what to do, and delete sentences a reader who landed on the page does not need.
The subject is a person, a program, or an instruction; files and directories do not want or care.

### Background opening

Every living todo body, and every inbox entry once it is more than a raw dump, starts with a short Background opening, placed after properties and drawers.
Write it for the human returning after weeks without the chat.
Use plain sentences, not a subheading:

```org
Background: this follows up on ….
Earlier we …, but observed …, because ….
This task is ….
It is blocked on … until ….
```

The last line applies to WAIT items only.
Use semantic line breaks and dry technical prose.
Qualify every PR and issue number with its repository (myrepo#739, not #739); bare numbers are ambiguous across repos.
Do not invent facts.
Where a fact is missing, write what is known and mark the gap `(context unknown)`.
