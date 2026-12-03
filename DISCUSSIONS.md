# Discussions

Nothing from Discussions goes into the work queue without the approval of the owner. A discussion is a request, not a task.

This page is for a person or an AI agent who starts a GitHub Discussion of Cardbox to report a bug, give an idea, or ask a question.

## Before you write

- Search the Discussions and the issues first. If your topic is there, add to it, or link it from yours.
- Give each discussion one topic. Two bugs are two discussions.
- Pick the category: **Bug**, **Idea**, or **Question**. The form of each category asks for the facts below.
- Do not report a security problem in a discussion. Report it in private, as [SECURITY.md](SECURITY.md) says.

## How to write

- Follow [WRITING.md](WRITING.md): short sentences, one fact each.
- Give facts that a reader can check: a version, a command, an output.
- Paste text as text. A picture is for a fault of a drawing or a layout only.
- Leave out private data: names of people, user names, host names, paths of your home folder, tokens, and keys. Change them in the logs that you paste.
- Use invented names for players and teams. Add no real player, team, league, or card maker brand.
- Do not post code copied from a project with a copyleft license. Text and scripts of a discussion can go into the project under the MIT license.

## A bug

The coordinator of the project must see the fault. Give:

| Field | What to give |
|---|---|
| Version | The commit of Cardbox, the lines of `ztcl version` and `ztk version`, and the platform. |
| UI | Desktop, Tk mobile, native iOS, native Android, web, or CLI. |
| Steps | The commands or the actions from the start, with the flags such as `--ui mobile`. |
| Expected | The result that you expect, as text. |
| Got | The result that you got, as text: the output, the error message, and `errorInfo`. |
| Card | For a fault of the model or the store: the card record or the JSON as text, with invented names. |

## An idea

The owner decides which ideas the project takes. Give:

| Field | What to give |
|---|---|
| The problem | Who needs it, and what they do today in its place. Start with the problem. |
| The surface | The command, the option, the view model, the API of ztk, or the page that you propose, with one example. |
| What it must not break | The content rules, the layers of section 6.2, the capabilities of `ztcl.project`, and the rule of no dependency. |
| Size | Your guess: a small change, a new command, or a new module. |
| Alternatives | What you tried, and why it does not solve the problem. |

## A question

Say what you read first: the README, the API map, a guide, or the example. Then ask the question. The answer can become a change of that page.

## What happens next

1. The coordinator reads the discussion and gives it one label: **needs-info**, **ready**, **duplicate**, or **declined**, with the reason.
2. For a discussion that is ready, the coordinator writes a summary for the queue: the scope and the checks that show the work is done.
3. The owner approves the summary or not. With the approval, the coordinator makes an issue and links it from the discussion.
4. An agent of the project does the work of the issue. The project gives no dates.