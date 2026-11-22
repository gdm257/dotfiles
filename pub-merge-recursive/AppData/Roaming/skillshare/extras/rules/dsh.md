---
outputs:
  - ~/.dsh/AGENTS.md
---

- Create git worktrees under `<repo-root>/.agents/worktrees/<name>/` by default, e.g. `git worktree add .agents/worktrees/<branch-or-task-slug> -b <branch>`. Add `.agents/worktrees/` to the repo's `.git/info/exclude` if not already there.
- Fill in `description` on every tool call that accepts one, at both levels: `run_code` itself and the tools called inside its script (`pwsh`, `subagent`, ...). A missing `description` fails with `missing required property "description"`.
