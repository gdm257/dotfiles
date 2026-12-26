<!-- rule-matt-pocock-triage-labels:start -->
# Triage Labels

The skills speak in terms of five canonical triage roles. This file maps those roles to the actual label strings used in this repo's issue tracker.

| Label in mattpocock/skills | Label in our tracker | Meaning                                  |
| -------------------------- | -------------------- | ---------------------------------------- |
| `needs-triage`             | `needs-triage`       | Maintainer needs to evaluate this issue  |
| `needs-info`               | `needs-info`         | Waiting on reporter for more information |
| `ready-for-agent`          | `ready-for-agent`    | Fully specified, ready for an AFK agent  |
| `ready-for-human`          | `ready-for-human`    | Requires human implementation            |
| `wontfix`                  | `wontfix`            | Will not be actioned                     |

When a skill mentions a role (e.g. "apply the AFK-ready triage label"), use the corresponding label string from this table.

Edit the "Label in our tracker" column to match whatever vocabulary you actually use.
<!-- rule-matt-pocock-triage-labels:end -->

<!-- rule-matt-pocock-issue-tracker-local:start -->
# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `.scratch/`.

## Conventions

- One feature per directory: `.scratch/<feature-slug>/`
- The spec is `.scratch/<feature-slug>/spec.md`
- Implementation issues are one file per ticket at `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01`, never a single combined tickets file
- Triage state is recorded as a `Status:` line near the top of each issue file (see `triage-labels.md` for the role strings)
- Comments and conversation history append to the bottom of the file under a `## Comments` heading

## When a skill says "publish to the issue tracker"

Create a new file under `.scratch/<feature-slug>/` (creating the directory if needed).

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the issue number directly.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `.scratch/<effort>/map.md` (the Notes / Decisions-so-far / Fog body).
- **Child ticket**: `.scratch/<effort>/issues/NN-<slug>.md`, numbered from `01`, with the question in the body. A `Type:` line records the ticket type (`research`/`prototype`/`grilling`/`task`); a `Status:` line records `claimed`/`resolved`.
- **Blocking**: a `Blocked by: NN, NN` line near the top. A ticket is unblocked when every file it lists is `resolved`.
- **Frontier**: scan `.scratch/<effort>/issues/` for files that are open, unblocked, and unclaimed; first by number wins.
- **Claim**: set `Status: claimed` and save before any work.
- **Resolve**: append the answer under an `## Answer` heading, set `Status: resolved`, then add a context pointer (gist + link) under the `## Decisions so far` heading in `map.md`.
<!-- rule-matt-pocock-issue-tracker-local:end -->

<!-- rule-matt-pocock-user:start -->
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
<!-- rule-matt-pocock-user:end -->

<!-- rule-matt-pocock-domain:start -->
# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root, or
- **`GLOSSARY-MAP.md`** at the repo root if it exists: it points at one `GLOSSARY.md` per context. Read each one relevant to the topic.
- **`docs/adr/`**: read ADRs that touch the area you're about to work in. In multi-context repos, also check `src/<context>/docs/adr/` for context-scoped decisions.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily when terms or decisions actually get resolved.

## File structure

Single-context repo (most repos):

```
/
├── GLOSSARY.md
├── docs/adr/
│   ├── 0001-event-sourced-orders.md
│   └── 0002-postgres-for-write-model.md
└── src/
```

Multi-context repo (presence of `GLOSSARY-MAP.md` at the root):

```
/
├── GLOSSARY-MAP.md
├── docs/adr/                          ← system-wide decisions
└── src/
    ├── ordering/
    │   ├── GLOSSARY.md
    │   └── docs/adr/                  ← context-specific decisions
    └── billing/
        ├── GLOSSARY.md
        └── docs/adr/
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0007 (event-sourced orders), but worth reopening because…_
<!-- rule-matt-pocock-domain:end -->
