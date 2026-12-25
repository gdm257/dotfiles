---
outputs:
  - ~/.claude/rules/openspec.md
  - ~/.codex/AGENTS.md
  - ~/.dsh/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
---

## OpenSpec

在目标仓库执行任何 `openspec` 操作前，先确认 CLI 解析到的 root 就是该仓库：`openspec list --json` 的 `root.path` 必须等于目标仓库根。仓库没有 `openspec/config.yaml` 时 CLI 会向上回退命中父目录的 `openspec/`，此时 `root` 非空但指向别处，skill 的 Project check 不会拦截。

未初始化时沿用 skill 的 Project check 停下询问；用户选择初始化后，用下面的步骤替换 skill 的 `openspec init`（它会生成冗余 skills），这是「不要手建 `openspec/` 文件」的唯一例外：

1. 创建空的 `<repo-root>/openspec/config.yaml`。
2. 在 `<repo-root>` 运行 `openspec preset add default https://github.com/gdm257/cc-plugins`。
