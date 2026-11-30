# Claude Code Global Guidelines

## Code Style

### Comments

- **NEVER add inline comments** - neither in existing nor in new code
- Code should be self-explanatory
- Comments are only allowed in exceptional cases when the logic truly cannot be self-explanatory
- Don't add docstrings, comments, or type annotations to code that wasn't changed

## Git & Version Control

### Commits and Pull Requests

- **ALWAYS write commit messages in English** - never in German
- **ALWAYS write pull request titles and descriptions in English** - never in German
- Follow conventional commit format when applicable
- **ALWAYS push right after every commit** - run `git push` without asking, and set the upstream with `git push -u origin <branch>` when the branch has none
- Never force push unless explicitly instructed

## Customer Communication

### Ticket and Email Replies

- **ALWAYS copy customer/ticket replies to the clipboard via `pbcopy`** - never post them automatically (e.g., to YouTrack, GitLab, E-Mail)
- Show the drafted reply in the chat as well so it can be reviewed
- Only post a reply to an external system when explicitly instructed
