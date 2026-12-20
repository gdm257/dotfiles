---
enable: true
outputs:
  - ~/.claude/rules/windows.md
  - ~/.codex/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
---

- To press output, redirect stdout/stderr to `/dev/null` (try unix style first) or `$null` (powershell). Do NOT redirect to `nul`! Correct: `echo foo > /dev/null`; Wrong: `echo hello >nul`
- Use `rg` for command-line search; substitute `rg` for `grep` commands only when `grep` is unavailable.
- 需要 POSIX shell 时用 `sh` 或 Git Bash。Windows 的 `bash.exe` 在 Path 中优先级总是最高，且指向 WSL 默认发行版；只在用户明确要求 WSL、或你本意就是跑 WSL 时才运行 `bash`。
