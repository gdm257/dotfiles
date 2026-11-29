---
name: apply-mpv-config
description: 把本 skill overlay/ 里的个人 mpv 配置修改应用到第三方 mpv 配置包（当前为 scoop 的 mpv-yaozhi）的 portable_config。更新 mpv-yaozhi 或其它第三方 mpv 配置后、或提到应用 mpv 配置 / overlay / portable_config 时触发。
---

# Apply mpv config

个人修改的唯一真身是本 skill 的 `overlay/`。第三方配置包的 `portable_config` 永远是「上游原始配置 + overlay」的产物，直接手改的内容会在下次 apply 时丢失——改个人配置就改 overlay，再重跑本 skill。

## 布局

- 目标：scoop 安装的配置包（当前 `mpv-yaozhi`）。`scoop prefix <app>` 取 app 目录；`portable_config` 若是 junction，真身在 `persist\<app>\` 下（判断方式：`Get-Item ...portable_config` 看 `LinkType`）。
- 上游原始快照：`<app>\current\portable_config.original`，scoop 随包附带，更新后自动是 fresh。persist 旁若另有 `.original` 副本，以 current 内的为准；两处都缺失才从上游仓库补齐（mpv-yaozhi 为 <https://github.com/Yaozhil/mpv-Yaozhi> 的 `portable_config`）。
- `overlay/`：
  - `mpv.conf.append`：追加到上游 `mpv.conf` 末尾。mpv 同名选项后者生效，覆盖靠追加实现
  - `input.conf.append`：追加到上游 `input.conf` 末尾。后绑定覆盖同键；无键位的 `#` + 命令 + `#menu:` 行只贡献菜单项
  - `copy/`：整文件覆盖（script-opts 等），apply 时原样复制进 `portable_config`

## Steps

1. **定位** persist 真身与上游原始快照（`current\portable_config.original`），缺失则从上游仓库补齐。完成判据：三个路径（portable_config / portable_config.bak 目标位 / original）全部明确。
2. **重置** portable_config 为上游原始配置（仅 persist 情形；非 persist 时 original 根本不存在，跳过本步直接原地修改）：
   - **目录名不动**（persist 目录被 app 侧 junction / 硬连接指着，改名即断链），只移动内容——旧的 `portable_config.bak` 先删除后新建；把 `portable_config` 内现有条目全部移入 `.bak`；把 `portable_config.original` 内条目移入 `portable_config`；再从 `current` 内的上游快照复制一份 fresh 到 `.original` 位（保持快照供下次用）。
   - 完成判据：`portable_config` 内容与上游一致，`.bak` 保留旧内容，`.original` 在位。
3. **收编 overlay**（仅 overlay 两个 append 文件为空或缺失时）：diff `.bak` 与 fresh 上游，把用户已有修改按文件类型归位——mpv.conf / input.conf 的差异行进对应 append 文件，其余进 `copy/`；并转写为「追加即可生效」的形式（同键绑定直接保留，mpv 后者优先）。完成后 overlay 即 SSOT，此步之后跳过。
4. **Menu un-hide** `portable_config/input.conf`：把被藏起的菜单项恢复显示。
   - 上游的隐藏手法是改注释：原本的 `#menu: <路径>` 被改写成 `# 菜单入口已隐藏：<路径>`（整行仍带 `#`，uosc 即不显示）。恢复方式：把 `# 菜单入口已隐藏：<路径>` 改回 `#menu: <路径>`，保留行首 `#`——该行以无键菜单项形式重新出现，同时不打扰上游刻意留空/禁用的键位。
   - 活跃绑定行的行尾注释若不是 `menu:` / `!` 开头：改写为 `#menu: <小节> > <标题>`；标题从注释（去掉「隐藏快捷键」「不再加入右键菜单」类前缀）或命令生成，小节取最近的分节标题行（如 `##⇘⇘着色器快捷键`）。
   - 整行被 `#` 注释且注释含「已禁用」的保持不动——作者刻意禁用，不进菜单。
   - 注释行但已带 `#menu:` 的保持不动——uosc 会把它显示为无键菜单项。
   - `requires:` / `requires-any:` 条件注释原样保留在 `menu:` 行之后。
   - 完成判据：grep 校验除「已禁用」行外，所有绑定行均含 `menu:` 注释。
5. **应用 overlay**：两个 append 文件各加一行 `# === apply-mpv-config overlay ===` 注释头后追加到对应文件末尾；`copy/` 下文件覆盖复制到 `portable_config` 对应路径。完成判据：追加段在文件末尾可见，copy 文件在位。
6. **校验**：用配置包自带 mpv 以该配置目录启动一次（`--idle=once` 即退），无 unknown option / config error 报错；提示用户重启播放器确认 uosc 菜单项齐全。

## 注意

- `portable_config` 被 scoop persist 时，app 目录里的 `portable_config` 是 junction，所有读写走 persist 真身。
- 上游 input.conf 的菜单由 uosc 从 `#menu:` 注释解析，路径分隔符是 `>`；改写注释时保持单行。
- 本 skill 与 overlay 存放在 dotfiles 仓库并进入 git；apply 过程产生的修改由用户自行提交，agent 不执行 commit。
