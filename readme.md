# org-agentic template

This is a distilled example demonstrating the idea of using plaintext files for organising tasks and notes with an LLM agent.
Emacs Org mode is used for task management, and Markdown is used for note-taking.
Org keeps tasks as plain headings with TODO keywords, tags, and timestamps, so interactive Emacs and batch commands query and update the same files.
zk indexes the Markdown notes for search and listing without owning the format, so the garden stays readable as plain files.

## The four pieces

- `todo/` is the live Org store: one file per task, an inbox for raw capture, and an archive for cold storage.
  Conventions for this tree are in [`todo/README.org`](todo/README.org), and batch helpers are in [`todo/setup.el`](todo/setup.el).
- `AGENTS.md` is the agent instructions: how to start a session, capture and mutate tasks, and write durable notes.
- `notes/` is the knowledge garden: atomic markdown notes in `wiki/`, source records in `raw/`, indexed by [zk](https://github.com/zk-org/zk).
- `justfile` is the sitrep recipe: a plaintext session-start report over the working tree, the todo tree, and open pull requests.

## Explore in this order

1. This readme, for the shape of the stack.
2. [`todo/README.org`](todo/README.org), then the sample items under `todo/projects/birdcam/`, the raw capture in `todo/inbox/`, and the lists in `todo/life/`, `todo/calendar/`, and `todo/media/`.
3. [`AGENTS.md`](AGENTS.md), for the session loop that operates on the tree.
4. `notes/`, starting at [`notes/index.md`](notes/index.md): two atomic notes, one source record, and the zk notebook config.
5. [`justfile`](justfile), for what `just sitrep` reports.

## Adopt it

Use this repository as a GitHub template, or clone it and rename the root.
Then replace the sample data: the `birdcam` project, the inbox capture, the wishlist idea, and the notes.
Point `sitrep_repos` in [`justfile`](justfile) at your own repositories, and adjust the tag list in [`todo/setup.el`](todo/setup.el) to your areas.
Keep the layout, or change it; record your choices in [`todo/README.org`](todo/README.org).

## Requirements

Emacs (with Org, which ships with it) runs the todo helpers.
`zk` and `just` are optional: without them the files are still plain markdown and Org.
The `gh` CLI is only needed for the pull-request sweep in `just sitrep`.

## Relationship to org-todo-management

The Org layer is documented in [org-todo-management](https://github.com/rgoulter/org-todo-management), with a runnable command demo in [emacs-org-task-management-demo](https://github.com/rgoulter/emacs-org-task-management-demo).
This template shows the full stack assembled: the todo tree plus the instructions, garden, and sitrep that the Org layer alone does not include.
It links those docs rather than vendoring them; add the submodule if you want them offline.
