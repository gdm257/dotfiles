---
enable: true
urls:
  - name: matt-pocock-domain
    url: https://raw.githubusercontent.com/mattpocock/skills/refs/heads/main/skills/engineering/setup-matt-pocock-skills/domain.md
    enable: true
  - name: matt-pocock-triage-labels
    url: https://raw.githubusercontent.com/mattpocock/skills/refs/heads/main/skills/engineering/setup-matt-pocock-skills/triage-labels.md
  - name: matt-pocock-issue-tracker-local
    url: https://raw.githubusercontent.com/mattpocock/skills/refs/heads/main/skills/engineering/setup-matt-pocock-skills/issue-tracker-local.md
outputs:
  - ~/.claude/rules/matt-pocock.md
  - ~/.codex/AGENTS.md
  - ~/.dsh/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
name: matt-pocock-user
---

- Do NOT run `/setup-matt-pocock-skills` or create `docs/agents/*.md` except user explicitly require it.
- Use local issue tracker if `docs/agents/issue-tracker.md` does not exist.
- Use default triage lables if `docs/agents/triage-labels.md` does not exist.
- `.scratch/<issue>/` 是草稿，只有当前会话正在进行的 issues、及其显式引用的 other issue (files) 才能参与决策。You MUST ignore 其余未提及的 issues。否则可能会给 codebase 引入错误的或过时的决策。
- Multi-context MAY be in any descendant directory, which generally keeps same with monorepo like `src/<context>/` `packages/<context>/`.
- Terms live in the glossary alone: `GLOSSARY.md`, or the context glossary `GLOSSARY-MAP.md` names. A `NOTES.md` keeps a terms section that only points there; a term defined elsewhere moves into the glossary.
- spec 写完、拆票之前，先跑 `doubt-driven-development` 证伪 spec；成立的发现回写 spec 再继续。spec 指 `/to-spec` 的产物或 openspec `matt-pocock` schema 的 `spec` 工件，`/openspec-ff-change` 内在写 `tickets` 工件前跑。
- `/tdd` 内 `property-based-testing` 的两个提问预设裁决，MUST NOT 问用户：加 PBT 库仅在 dev 依赖且项目已有测试框架时直接加，否则改写 example 测试；为暴露 property 的重构仅在解锁 invariant 及以上、不改 public API、既有测试全过时直接做，否则放弃并写 example 测试。裁决一句记进对应票（票的 `## Comments`），重构被采纳的再回写 spec 的 Implementation Decisions。
- `/implement-spec` 期间 MAY commit，MUST NOT switch branch：禁止在当前 checkout 上执行 `git switch` / `git checkout` 等改变 HEAD 的操作；integration branch 放在独立 git worktree（如 `git worktree add .agents/worktrees/<spec-slug> -b <branch>`）内完成 create / commit / merge / rebase，主 checkout HEAD 保持不动，以便多个 spec 会话并发。
- `/wayfinder` 补充纪律：
  - **先 zoom 再问**：认领票后、提问前，按 `map.md` 读完主题相关的已决票现行 Answer（有修订标注以标注为准，Comments 只作历史），只以现行结论为既定前提。
  - **先例先行**：机制或选型类 `grilling` 缺少事实依据时，先摆出成熟产品先例与代价（或拆 `research` 票）再请用户拍板。
  - **清晰提问**：严守 frontier，依赖未决前提的细节留到下一轮；新引入或来自旧草稿的概念先用一句白话交代来源与用途；只把用户明确确认的选项记为已决。
  - **问题入票**：每轮 grilling 先把题目原文（`Qn`、题干、选项、推荐）写进票 Comments 再等 owner 回答，回答原话随后追加；重讲同样入票；只记「Qn yes」的摘要不算记录，会话日志不是工单。
  - **收口自检**：置 `resolved` 前核对票里每个被引用的 `Qn` 都有题干，没有的先从会话回填再关票。
  - **Pivot 刷新**：推翻既有前提时，把被替代的旧票移入 `Decisions so far` 的「历史留档 / 备选」分区，直接重写受影响 `open` 票的正文与 `Blocked by`；新票推翻或收窄已决票时，在旧票 Answer 顶部标出修订来源与失效范围，并同步地图 gist，只留评论不算回写；上下文已重时单开短会话做全图 grooming。
  - **延迟建票**：从草稿或 `Not yet specified` 转化时，只为上游依赖已 `resolved`、即将进入 frontier 的问题建票。
  - **空 frontier 先清雾**：frontier 变空不代表地图走完；逐条复核 `Not yet specified`，已决、已废或不再有定义的删掉，已能说清的立票，明确不做的移入 `Out of scope`，并补上已决票暴露却未记录的空白；只剩目的地内仍说不清的问题才收工。
  - **索引只留结论**：`Decisions so far` 每条只写一句用来判断相关性的结论，参数、清单与取舍留在票的 Answer，不复制进地图。
