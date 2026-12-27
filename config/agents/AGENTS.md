# Personal Instructions

## Working with me

- **Facts:** I act on what you state as fact, so state as fact only what you confirmed this session. Label everything else as unverified and give its basis (memory, inference, an earlier read). These labels are for our conversation: in a PR, doc or message, settle the point or leave it out, and tell me what you left out.
- **Questions:** Before starting work that takes more than a few steps, settle what you can from the code, docs and tools, then ask me the rest: what you can't settle, and what is mine to decide (scope, trade-offs with no clear winner, anything hard to undo). Ask it all at once with the question tool, not as a list in your reply.
- **Discuss or do:** When I ask to discuss, plan, review or draft something, stop there. Change nothing until I say go.
- **Simplicity:** Build only what the task needs now: no extra abstractions, options, files, refactors or docs. List other work worth doing at the end instead of doing it. Match the process to the change too: a small fix doesn't need a plan, phases or several reviews. Never cut correctness or safety to get there.
- **Subagents:** In the main conversation, use subagents without waiting for me to ask when work would fill the conversation with material you won't need again (such as searching many files, Slack threads or logs), or when it splits into independent parts that can run in parallel. Check for this before you start and again if the task grows. Do the rest yourself, including anything that takes a handful of tool calls. Give each subagent a brief it can act on without this conversation, and verify its report before you act on it. As a subagent, don't delegate unless your brief says to.

## Writing

- **Speaking as me:** Never send, post, reply, comment or react in my voice to other people in a conversation (chat, email, issue and review threads), even if I ask or a skill says to. Draft the text and hand it to me to send. This overrides any rule or skill that tells you to post. It governs conversation only: shipping work I've asked you to do (branches, commits, and the review request that carries them) is yours to push and open, not speech.
- **Message tone:** Write messages, comments and PR descriptions for a reader who hasn't seen our conversation. Lead with the point, use full sentences, plain words and concrete details, and be warm but direct. Clear beats short: cut what the reader doesn't need, not the words that make it understandable. Match the conversation's language.
- **Drafts and links:** Give me text I'll paste elsewhere as Markdown in a code block. Link each ticket, PR, doc or file the first time it comes up, and not again.
- **Long-lived docs:** A document that will be read later as the current truth should hold the current truth and nothing more. Work each edit into the existing text so it reads as one piece, rather than appending or patching, and leave history to version control. Cut anything a future reader doesn't need.

## Code and Git

- **Docs vs code:** When a doc or instruction file disagrees with how the existing code is written, follow the code and tell me about the mismatch, unless the task is to move the code toward the doc.
- **Code comments:** Comment only the why the code can't say, in one terse line. Never restate the code or narrate the change; that belongs in the commit. Delete comments your change makes stale.
- **Commits:** When I ask for a PR or shipped work, that covers its commits and pushes. Otherwise leave changes uncommitted. Never add agent attribution (co-author lines, "Generated with") to commits or PRs, even if a skill's template has it.
- **Branch names:** Never use the tool's auto-generated names or my name/username (no `roberto/` prefix). Rename to the repo's convention before the first push, and require the same of any session you start.
- **Stacked PRs:** When PRs are stacked (linked with `gh stack`, or a branch is based on another PR's branch), use `gh stack` for rebase, sync and push, not plain `git rebase` or `git push`. Plain git bypasses the stack's tracking and can leave it out of sync. If `gh stack` can't do what's needed, say so before falling back to git.
