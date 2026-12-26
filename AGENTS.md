home 仓库：整棵 home 目录纳入 git，ignored 树（apps/scoop、libraries/、codebase/、state/ 等）远比被追踪内容庞大。

## File discovery

- 内容搜索用遵守 `.gitignore` 的工具（`rg`；`grep` 默认不遵守，同条只作指名搜索）。多数 agents 的按名发现工具（glob/file-listing）不遵守 `.gitignore`，海量 ignored 文件会灌满结果上限并带偏排序。
- 按名发现优先用 `fd`（默认遵守 `.gitignore`）；agents 的 glob 只在已指向具体子树时使用，全仓库按名发现也可用 `git ls-files --cached --others --exclude-standard` 加 pattern 过滤。
- `.gitignore` 不是访问控制：ignored 文件照样可被 `glob` 列出、`read` 直读、`grep` 指名搜索，secrets 的存放与授权不依赖它。

## Workflows

重复性流程的 spec 在 `workflows/`，按名索引，新增 workflow 加一行：

- `sync-skillshare.md`：改了 skillshare 的 skill（经 `install` / `update`）或 rule（`extras/rules/*.md` 正文）之后部署并入库。`skillshare sync --global` 只管 skills，`skillshare sync extras --global` 只管 rules。各 agent 目录下的 `AGENTS.md`、`.claude/rules/*.md` 是它生成的 outputs，改内容回 source。

没有 spec 的循环用 `/loop-me` 立项。

## Checks

- 运行仓库检查一律走 `task ci*` 任务。`task ci` 跑全部，单项用 `task ci:check:<name>`（漂移检查）或 `task ci:test:<name>`（fixture 套件）。
- 新增检查时，在 `ci:check:*` 或 `ci:test:*` 下加对应任务，并挂进 `task ci`。

## Taskfile

- 新增任务组时，实现放进 `taskfile.d/` 并以 `internal: true` include，公开入口在 `taskfile.yaml` 顶层显式定义，插在 `manifests:*` 之前。