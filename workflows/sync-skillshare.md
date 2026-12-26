# 用 skillshare 部署 skills / rules

状态：草稿（2026-12-26）。

## Goal

skillshare 源变了之后，用一条命令把它部署到所有 agent，确认落盘，把 source 和 outputs 一起入库。skills 和 rules 是两条独立的循环，各有自己的命令、验证和 commit scope。

## Trigger

事件触发，由用户在对话里说「sync skillshare」或在终端直接跑。没有定时。

- skills：源是纯远程（见 SSOT rule），本地不手改。`skillshare install` / `update` / `uninstall` / `enable` / `disable` 改变了远程 skill 集合之后触发。
- rules：手改了 `extras/rules/*.md` 的正文之后触发。

## Steps

### skills

1. `skillshare sync --global`。不带子命令就是 skills only。
2. 按 Verification 检查。
3. commit：源侧 manifest + 各目标里的 skill 目录和 manifest，scope `skillshare/skills`，信息沿用 `ci(skillshare/skills): ...`（上游更新）或 `fix(skillshare/skills): ...`（启用、禁用、增删）。

### rules

1. `skillshare sync extras --global`。
2. `--dry-run` 若报 `files skipped`，加 `--force` 重跑。ruler 的 merge 目标里曾有 0 字节占位，不带 `--force` 会静默跳过。
3. 按 Verification 检查。
4. commit：`extras/rules/X.md` 源 + 全部 tracked 的 outputs，scope `skillshare/rules`，信息 `fix(skillshare/rules): ...`。

## Verification

全部通过才算部署完成，任一条不过即阻塞：

- skills：`skillshare status` 每个目标都是 ✓ copied，数量与 Source 一致；各目标里 `.skillshare-manifest.json` 的 `updated_at` 晚于本次 sync 开始时间。
- rules：改动的那一行在该 rule 文件 frontmatter `outputs` 列出的每个文件里都能 grep 到；`skillshare sync extras --global --dry-run` 报 up to date。
- 两者：`git status` 的变更集合只含本次循环对应的源和 outputs。outputs 变了源没变，或源变了 outputs 没变，都是同步链断了。

## Blocked states

- Verification 任一条不过：不重试超过一次，不手改 outputs（下次 sync 会覆盖），保留现场，报哪一层、什么命令、什么输出。
- `--force` 后 `--dry-run` 仍报 `files skipped`：ruler 扩展异常，`skillshare doctor`。

## Constraints

- rules 只改正文。frontmatter `urls` 拉的上游块本地改了会被覆盖；要改上游块走 mattpocock/skills。
- outputs 是生成物，永远不直接编辑。
- 本 spec 不含远程 skill 的上游检查（`skillshare check` / `update`）和 skillshare CLI 升级，见 NOTES.md 候选循环。
