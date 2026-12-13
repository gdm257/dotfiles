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

在目标仓库执行任何 `openspec` 操作前，先确认该仓库根目录存在 `openspec/config.yaml`；缺失时 CLI 会向上回退命中父目录的 `openspec/`。

初始化缺失的仓库时，直接创建配置而非运行 `openspec init`（`openspec init` 会生成冗余 skills）：

1. 创建空的 `<repo-root>/openspec/config.yaml`。
2. 在 `<repo-root>` 运行 `openspec preset add default https://github.com/gdm257/cc-plugins`，确保 `default` 作为 `presets` 列表第一项。
