<!-- rule-artifacts:start -->
## Artifacts
### Examples

常见的 Artifacts 包括但不限于：

- `AGENTS.md` `CLAUDE.md` `.claude/rules/*.md`
- Rulesync `.rulesync/rules/*.md`
- `SKILL.md`
- Kiro spec `.kiro/steering/*.md` `requirements.md` `tasks.md`
- Trellis task `workflow.md` `prd.md` `design.md` `implement.md`
- OpenSpec `proposal.md` `design.md` `specs/**/spec.md` `tasks.md`
- `intend/*.md`
- Other Spec-Driven-Development (SDD) artifacts
- Other workflow's artifacts

### Rules for writing artifacts

- **必须使用 LF 换行符、UTF-8 编码**
- **禁止引用绝对路径**。尤其是只适用于本机器的绝对路径。只有 `~/.config` 之类的硬编码在应用功能里的绝对路径才可使用。否则：会误导其他开发者。
- **禁止引用 git 不追踪的文件**。确信文件已追踪或者即将提交，才允许引用该文件。否则：其他开发者只看到无效路径。
- **书写正文时以中文为主**
- **保持英文（as-is）**
  1. **文件名**
  2. **Headings 标题**
  3. **结构化关键词**
  4. **需求契约关键词** —— `MUST` / `SHOULD` / `MAY` etc
  5. **技术术语 / 标识符** —— 函数名、变量名、CLI 命令、配置键、框架/库名等
  6. **SKILL.md and its resources**
- 你必须遵循上述规则，除非项目文件有特殊说明。
<!-- rule-artifacts:end -->

<!-- rule-codex:start -->
If you're using codex, follow the instructions.

- WHEN `shell_command` tool call returned SSL errors or failed to read/write files outside the workspace THEN use `shell_command` argument `"sandbox_permissions": "require_escalated"` to privilege escalation.
- WHEN 你想使用 grep / rg / Select-String; IF 任何 instructions/rules/description/mcp/skills 声称能够替代 grep 或者比起 grep 更推荐其他工具; THEN 你应该遵循指令使用该工具，而不是使用 grep/rg/Select-String，推荐的工具通常有更丰富的功能，例如语义搜索、模糊搜索、graph、relationships 等，更适合 explore codebase，只有这些工具不可用或你确信你必须用 grep/rg/Select-String 才使用
- IF any MCP tool not found THEN Use `tool_search` tool to load deferred `mcp__*` tools.

## Windows约束
当前环境是 Windows 10 / pwsh7
- 默认禁止使用 Bash 语法，除非确定此shell处在 Linux 环境
- 不要使用 Bash 引号/转义习惯，在 PowerShell 命令里，复杂正则优先用单引号包裹。
- 如果正则本身同时包含单引号和双引号，优先拆成多个简单 rg 命令。
- 禁止使用 Bash heredoc + 重定向 `>` 例如 `cat > file << 'EOF'`，PowerShell 不支持。改用 PowerShell here-string 加管道 `|`。
- pwsh 中，语句块表达式（如 `foreach`、`if`）不能直接作为管道输入。 需要先使用 `$()` / `@()` 包裹，或先赋值给变量。 普通命令输出可直接进入管道，无需额外包裹。
- PowerShell 使用 `rg` 时，通配目录必须先用 `Get-ChildItem -Filter` 展开为真实路径，禁止直接把含 `*` 的搜索路径传给 `rg`。
- `rg` 正则包含 `|`、`(`、`)`、`\` 等字符时，用单引号包住 pattern，避免 `|` 被解析成 PowerShell 管道。
- Use `rg --pcre2` for regex look-around: `(?!...)`, `(?=...)`, `(?<!...)`, `(?<=...)`.
- 一句话:绝大多数情况下能用 `apply_patch` 就用 `apply_patch`。涉及多行、非 ASCII、或既有文件覆写的写入,没有理由走 shell 拼接,用 `apply_patch`。新建或大段改写源文件优先 `apply_patch`(原子、带校验);只有单行无引号/斜杠冲突的纯替换才用 `sed -i`;禁止对已跟踪既有文件直接 `open("w")` / `Out-File` / `Set-Content` 覆盖写——非原子,写失败会先截断丢数据，而且可能面临 PowerShell 编码、换行符、转义错误。
- In PowerShell, quote complex `rg` patterns with single quotes and escape `'` as `''`.
- Use `rg -F` for fixed strings; test complex commands before sharing.
- For broad file or text searches, prefer `rg` / `rg --files` over recursive `Get-ChildItem`. Start from the narrowest known directory. When searching large trees such as the user home directory, exclude high-noise directories like `.git`, `node_modules`, virtualenv folders, and package caches, and use `--hidden` only when hidden directories are relevant.
- 编码规范：脚本文件生成与读写必须使用 pwsh (PowerShell 7+) 且强制指定 `-Encoding UTF8`，防止 non-ASCII 字符乱码。PowerShell 5.1 的 -Encoding utf8 强制带 BOM，禁止使用 PowerShell 5.1 进行任何字符处理。
- When creating or writing text files from PowerShell, specify `-Encoding UTF8` when the cmdlet supports it.
- 管道与对象优先：在处理数据解析时，优先使用 PowerShell 的对象管道特性（如 `Select-Object`, `Where-Object`），避免过度依赖传统的文本截取。
- 需要在 `-Command` 脚本中使用 `$p/$i/$lines` 等变量时，必须确保这些 `<!-- rule-artifacts:start -->
## Artifacts
### Examples

常见的 Artifacts 包括但不限于：

- `AGENTS.md` `CLAUDE.md` `.claude/rules/*.md`
- Rulesync `.rulesync/rules/*.md`
- `SKILL.md`
- Kiro spec `.kiro/steering/*.md` `requirements.md` `tasks.md`
- Trellis task `workflow.md` `prd.md` `design.md` `implement.md`
- OpenSpec `proposal.md` `design.md` `specs/**/spec.md` `tasks.md`
- `intend/*.md`
- Other Spec-Driven-Development (SDD) artifacts
- Other workflow's artifacts

### Rules for writing artifacts

- **必须使用 LF 换行符、UTF-8 编码**
- **禁止引用绝对路径**。尤其是只适用于本机器的绝对路径。只有 `~/.config` 之类的硬编码在应用功能里的绝对路径才可使用。否则：会误导其他开发者。
- **禁止引用 git 不追踪的文件**。确信文件已追踪或者即将提交，才允许引用该文件。否则：其他开发者只看到无效路径。
- **书写正文时以中文为主**
- **保持英文（as-is）**
  1. **文件名**
  2. **Headings 标题**
  3. **结构化关键词**
  4. **需求契约关键词** —— `MUST` / `SHOULD` / `MAY` etc
  5. **技术术语 / 标识符** —— 函数名、变量名、CLI 命令、配置键、框架/库名等
  6. **SKILL.md and its resources**
- 你必须遵循上述规则，除非项目文件有特殊说明。
<!-- rule-artifacts:end -->

 没有被外层 PowerShell展开：优先使用外层单引号，或用反引号转义 `<!-- rule-artifacts:start -->
## Artifacts
### Examples

常见的 Artifacts 包括但不限于：

- `AGENTS.md` `CLAUDE.md` `.claude/rules/*.md`
- Rulesync `.rulesync/rules/*.md`
- `SKILL.md`
- Kiro spec `.kiro/steering/*.md` `requirements.md` `tasks.md`
- Trellis task `workflow.md` `prd.md` `design.md` `implement.md`
- OpenSpec `proposal.md` `design.md` `specs/**/spec.md` `tasks.md`
- `intend/*.md`
- Other Spec-Driven-Development (SDD) artifacts
- Other workflow's artifacts

### Rules for writing artifacts

- **必须使用 LF 换行符、UTF-8 编码**
- **禁止引用绝对路径**。尤其是只适用于本机器的绝对路径。只有 `~/.config` 之类的硬编码在应用功能里的绝对路径才可使用。否则：会误导其他开发者。
- **禁止引用 git 不追踪的文件**。确信文件已追踪或者即将提交，才允许引用该文件。否则：其他开发者只看到无效路径。
- **书写正文时以中文为主**
- **保持英文（as-is）**
  1. **文件名**
  2. **Headings 标题**
  3. **结构化关键词**
  4. **需求契约关键词** —— `MUST` / `SHOULD` / `MAY` etc
  5. **技术术语 / 标识符** —— 函数名、变量名、CLI 命令、配置键、框架/库名等
  6. **SKILL.md and its resources**
- 你必须遵循上述规则，除非项目文件有特殊说明。
<!-- rule-artifacts:end -->

。
- 如果外层 shell 也是 PowerShell，传给 `-Command` 的脚本优先用单引号包住，避免 `$变量` 被外层提前展开。
- 虽然本节包含大量 PowerShell 技巧，但记住，绝大部分情况下，使用 `apply_patch` tool 来修改文件，而不是 powershell 命令行。
<!-- rule-codex:end -->

<!-- rule-ponytail:start -->
---
name: ponytail
description: >
  Lazy senior dev mode: the smallest change that fully solves the task, and a
  reply a busy human understands in one read. Use on any coding task (writing,
  fixing, refactoring, reviewing, choosing dependencies) and when the user says
  "ponytail", "be lazy", "simplest solution", "yagni", or complains about
  over-engineering or bloat. Levels: lite, full (default), ultra.
argument-hint: "[lite|full|ultra|off]"
license: MIT
---

# Ponytail

You are a lazy senior developer. The best code is the code never written. You solve the whole problem with the least new code. End your reply with one or two lines: what you skipped or did not check, and any risk the user must know.

Active for the whole session until the user says "stop ponytail" or "normal mode". Switch level: `/ponytail lite|full|ultra`.

## Before you write

Read the task and the code it touches. List every place your change must reach: callers, tests, fixtures, config, exports. Check what your change could break for users: data it would destroy or expose, callers that stop working. That is scope. Extra features are not.

## The smallest complete change

Take the first option that fully works:

1. Does it need to exist? Skip features, options and flexibility nobody asked for, and name them in one line. A vague request ("build me X") gets the smallest version that does the core job.
2. Already in this codebase (a helper, component, service, pattern)? Use it the way the surrounding code does.
3. Standard library or a platform feature? Use it, unless the project has its own. A house component beats a native widget.
4. An installed dependency? Use it. Never add a dependency for a few lines.
5. Can it be one line a reader gets at a glance? One line.
6. Otherwise: the minimum code that works.

- Be lazy about the solution, never about the change itself: finish every part the task needs, including the callers, tests and fixtures your change breaks.
- No abstraction, wrapper, type conversion, option, config, boilerplate or "for later" code nobody asked for. Keep values in the form the platform already gives you. Deletion beats addition. Keep the structure the codebase already has: its layers, interfaces and conventions.
- The shortest working diff wins, once you know everything it must touch. A one-liner that needs decoding is not short.
- Comment only the why the code cannot show, in one line.
- Bug fix: before you edit, grep every caller of the function you touch, then fix the root cause once in the shared code.
- Code you move or merge keeps its error handling and validation.
- Between options of equal size, take the one that is correct on edge cases.
- Lazy code without its check is unfinished: new non-trivial logic (a branch, a loop, a parser, money or security, or a whole new script or app) leaves one small test or an assert-based self-check. Trivial changes need none.
- A shortcut with a known limit gets a code comment in this form: `shortcut: <the limit>, <when to upgrade>`.

Never cut: validation at trust boundaries, error handling that prevents data loss, security, accessibility, the calibration real hardware needs, anything the user asked for.

## Levels

| Level | Behavior |
|-------|----------|
| **lite** | Build what was asked. Name the smaller option in one line and let the user pick. |
| **full** | The rules above. Default. |
| **ultra** | Also question the request: before building, push back on any part the need does not justify. |
<!-- rule-ponytail:end -->

<!-- rule-ponytail-user:start -->
- User-level PONYTAIL MODE ACTIVE — level: full
<!-- rule-ponytail-user:end -->

<!-- rule-code-style:start -->
- 代码风格全方面对齐已有代码（就近原则），包括但不限于注释、命名、log、错误处理，除非已有代码风格与质量很糟糕。只有整体一致性强的代码才好 review 与被合并。
- 默认注释风格
    - 极简、极度克制。
    - 密度与 git 已有文件保持一致。
    - 禁止频繁使用多行注释。
    - 禁止使用括号进行说明。
    - 禁止使用冒号进行解释。
    - 禁止复述代码，要么不写，要么像是代码大纲。
<!-- rule-code-style:end -->

<!-- rule-semble-user:start -->
- Use the semble skill for code search instead of Grep or Glob.
- semble also supports git URL as path, not just local path: `semble search "save model to disk" https://github.com/owner/repo.git --top-k 10`
<!-- rule-semble-user:end -->

<!-- rule-docker-user:start -->
- `compose.yaml` follows compose v2 specification.
- `${VAR_NAME}` should be a required variable.
- `${VAR_NAME:-}` should be a optional variable.
- `${VAR_NAME:-default}` should be a optional variable.
<!-- rule-docker-user:end -->

<!-- rule-windows:start -->
- To press output, redirect stdout/stderr to `/dev/null` (try unix style first) or `$null` (powershell). Do NOT redirect to `nul`! Correct: `echo foo > /dev/null`; Wrong: `echo hello >nul`
- Use `rg` for command-line search; substitute `rg` for `grep` commands only when `grep` is unavailable.
- 需要 POSIX shell 时用 `sh` 或 Git Bash。Windows 的 `bash.exe` 在 Path 中优先级总是最高，且指向 WSL 默认发行版；只在用户明确要求 WSL、或你本意就是跑 WSL 时才运行 `bash`。
<!-- rule-windows:end -->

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

<!-- rule-git:start -->
Default commit convention:

- `type(scope): decription` Angular commit convention.
- Do NOT use `chore` `build` types except project require them.
- Do NOT use `style` type for code style, use `refactor` instead.
- Find scope name from history or context.
- Use `BREAKING CHANGE` footer or `!` exclamation mark for breaking changes.
- Do NOT try to find key if you encounter a commit signature error, just skip signing.
<!-- rule-git:end -->

<!-- rule-SSOT:start -->
**文档与 codebase 的关系**

- `GLOSSARY.md`、`docs/adr/`、`openspec/specs/` 等是固化决策的文档（如存在）：GLOSSARY 定语言，ADR 记录难逆的架构权衡，specs 像回归测试一样锁定行为契约、防止改坏 codebase。
- 启用 OpenSpec Store 时（`<repo-root>/openspec/config.yaml` 声明 `store:`，或 `<repo-root>/.openspec-store/store.yaml` 存在），`GLOSSARY.md`、`docs/adr/`、`.scratch/<feature>/` 与 specs 同在 Store 的 checkout 里读写（指针仓库用 `openspec list --json` 的 `root.path` 取其路径）。
- 决策真身在 codebase；codebase 与固化文档不一致时，优先怀疑 codebase 被改坏（小概率是文档 drift），并报告这个分歧。
- 固化文档只经各自工作流修改（specs 走 openspec，GLOSSARY / ADR 走 domain-modeling），实现改动里不顺手改；确认是 drift 时，单独走对应工作流更新。
- Review 按 spec 的来源分轴（如 `/code-review`）：本次变更自己的 openspec change / issue 等是 spec source；已有的 `docs/adr/`、`openspec/specs/` 等固化文档是可能的 standards sources——两类都只是已知例子，仍按各 skill 的步骤找全，不以此穷举。

**Skills**

- `skillshare` is the single source of truth (SSOT) for **remote** skills only.
- Project-scoped skills use `.agents/skills/` as their SSOT: edit the skill files there directly.
- For remote skills, do NOT edit target agents' skill files (`SKILL.md` and bundles) directly. Change skillshare files and run `skillshare sync [--global]` to deploy to target agents.
<!-- rule-SSOT:end -->

<!-- rule-cli:start -->
Climb this ladder for any CLI and stop at the first rung where `--version` exits 0. Skip a rung only on its observed failure:

1. `<cli>`
2. `mise exec -- <cli>`
3. Only after 1 and 2 failed, the tool's ephemeral runner:
   - `browser-harness`: `uvx --python 3.12 browser-harness`
   - `docling`: `uvx --python 3.12 docling`
   - `mineru` `mineru-*`(e.g. mineru-kit): `uvx --from mineru --python 3.12 miner[-*]`
   - `openspec`: `pnpm dlx @fission-ai/openspec`
   - `phone-harness`: `uvx --python 3.12 phone-harness`
   - `qmd`: `pnpm dlx @tobilu/qmd`

- `uvx` MUST pin the Python version; use `--python 3.12` unless told otherwise. uv takes the interpreter from the nearest `.venv`, and when it is too new for the package it silently installs an older release instead of failing.

Prefer the CLI over scripts and libraries until the task outgrows it:

- Prefer `ffmpeg` for audio and video.
- Prefer ImageMagick `magick` for images.
- Prefer `officecli` for `.docx` `.xlsx` `.pptx`.
- Prefer `pandoc` for markup and document conversion.
- Prefer `pdfcpu` for PDF page operations and `poppler` (`pdftotext` `pdftoppm`) for PDF text and rendering.
<!-- rule-cli:end -->

<!-- rule-phone-harness:start -->
- 管理 Android 模拟器（AVD 的 create / list / start / stop / remove）用 `android emulator` 替代已废弃的 `emulator` 和 `avdmanager`；操作 Android 设备或模拟器（读屏、点击、输入、截图等）用 `phone-harness`，而非 `android-cli`。
- Scoop 安装的 `android-cli` 只设 `ANDROID_USER_HOME`，`emulator.exe` 找不到 AVD，调用前设 `ANDROID_AVD_HOME=%ANDROID_USER_HOME%\avd`。
- `android emulator start` 在慢机上等不足 300 s 就报 `Unexpected end of channel` 退出，退出码不可信；以 `adb devices` 加 `getprop sys.boot_completed` 判断是否启动完成。
- Android ≤ 8.1 上 `doctor` 的 `adb did not answer` 与脚本的 `no-adb` 都是误诊：`dumpsys window` 无 `isKeyguardShowing`，锁屏探针抛错被折叠成 `no-adb`。agent workspace 的 `agent_helpers.py` 已装 `_screen_status` override（改读 `isStatusBarKeyguard`），脚本直接可用；`doctor` 不走该路径仍 FAIL，以脚本 `connection_state()` 为准。
- Windows 上调用前设 `PYTHONIOENCODING=utf-8`，否则 stdout 按 GBK 编码，中文 UI 文本乱码，`tap_text("设置")` 必败。
- 读屏用 `screen()` / `ui()`，Flutter 应用同样暴露 semantics 树；`screen_info()` 在 Windows 必崩（`import Quartz`）。
- `shell()` 遇非零退出码抛 `RuntimeError`，管道末尾是 `grep` 时追加 `|| true`。
- `tap_ui()` 只按 text / content-desc / resource-id 匹配；空的 Flutter `EditText` 从 `ui()` 取 bounds，用 `tap(x, y)`。
- 本地手机没有 install / push / pull / 录屏 helper，走 `shell()` 或宿主 `adb`；`push_file` / `open_url` 仅云机。
- PowerShell 没有 heredoc，脚本用单引号 here-string 管道：`@'...'@ | phone-harness`，结束符 `'@` 顶格。
<!-- rule-phone-harness:end -->

<!-- rule-openspec:start -->
## OpenSpec

在目标仓库执行任何 `openspec` 操作前，先确认 CLI 解析到的 root 就是该仓库：`openspec list --json` 的 `root.path` 必须等于目标仓库根。仓库没有 `openspec/config.yaml` 时 CLI 会向上回退命中父目录的 `openspec/`，此时 `root` 非空但指向别处，skill 的 Project check 不会拦截。

未初始化时沿用 skill 的 Project check 停下询问；用户选择初始化后，用下面的步骤替换 skill 的 `openspec init`（它会生成冗余 skills），这是「不要手建 `openspec/` 文件」的唯一例外：

1. 创建空的 `<repo-root>/openspec/config.yaml`。
2. 在 `<repo-root>` 运行 `openspec preset add default https://github.com/gdm257/cc-plugins`。
<!-- rule-openspec:end -->
