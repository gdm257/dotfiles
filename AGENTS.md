dotfiles 仓库。仓库根（本文件所在目录）是一个普通目录，不是 user home：user home 是 `%USERPROFILE%`（`~`），其中的 dotfile 是 symlink，指回本仓库的 `dotfiles/`（配置）、`state/`（状态）、`apps/`（scoop 等）。程序按 `~` / `Path.home()` / `USERPROFILE` 落盘的位置一律在 user home 下，与仓库根是两个不同路径；要找程序自己写出来的文件，去 user home 找，找不到再顺着 symlink 回到本仓库。

被追踪的是 `dotfiles/` 下的配置；ignored 树（apps/、libraries/、codebase/、state/ 等）远比被追踪内容庞大。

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