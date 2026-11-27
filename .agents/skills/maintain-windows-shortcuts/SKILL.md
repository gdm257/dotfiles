---
name: maintain-windows-shortcuts
description: 维护 Windows 开始菜单快捷方式：在 Programs 下新增/修改/移除 .lnk（支持子文件夹与系统级）。当用户提到开始菜单、Start Menu、Programs 快捷方式、往菜单里放或移除某程序时触发。
---

# Maintain Windows shortcuts

开始菜单快捷方式的唯一真身是 `manifests/windows-shortcuts.yaml`（repo 根相对路径）：改清单，再跑 receiver 收敛，不要手动放 .lnk。

## Steps

1. 编辑 `manifests/windows-shortcuts.yaml` 的 `items`：按下方字段表增改条目。移除快捷方式 = `state: absent` 保留为墓碑，不要整行移除。
2. 仓库根运行 `task manifests:shortcut:apply`，退出码 0 即收敛完成；system scope 在非管理员终端会 exit 1 并提示 administrator required，属预期，让用户换提权终端重跑。
3. 按 Angular 规范提交，如 `feat(manifest): add Start Menu shortcut for WezTerm`。

## item 字段

- `{ kind: menu-shortcut, path, target, args, workdir, scope, state }`
- `path`：相对 Programs 根的 .lnk 位置，可含子文件夹（祖先目录自动创建），无 `.lnk` 后缀自动补
- `target`：可执行文件路径，支持 `%VAR%` 展开（不存在会报错）；`args`/`workdir` 可选
- `scope`：`user`（默认，Start Menu\Programs）/ `system`（需管理员，Common Start Menu\Programs）
- `state`：`present`（默认）/ `absent`（删 .lnk，墓碑）
- 已存在但 target/args/workdir 与声明不一致时重写 .lnk，完全一致则跳过（幂等）
- `items` 按 path 字母序排列

## 自动找 items

用户没点名具体条目、清单缺项或要求「把现有菜单快捷方式收进来」时，按序收集：先取会话上下文里用户提到的程序，再导出系统现状补全。

Programs 文件夹（user 级，递归含子文件夹）：

```powershell
$sh=New-Object -ComObject WScript.Shell; $root=[Environment]::GetFolderPath('Programs'); Get-ChildItem $root -Recurse -Filter *.lnk | ForEach-Object { $s=$sh.CreateShortcut($_.FullName); "{0} -> {1} {2} | {3}" -f $_.FullName.Substring($root.Length+1),$s.TargetPath,$s.Arguments,$s.WorkingDirectory }
```

system 级换 `GetFolderPath('CommonPrograms')`（读不需管理员）。

过滤与转换：

- 系统与预装自带的条目不收：`desktop.ini`、卸载入口（名称含 Uninstall）、安装器残留目录、Accessibility/Accessories 等 Windows 默认文件夹；拿不准的列为待定让用户判
- 导出的 .lnk → `menu-shortcut`（`path` 取相对 Programs 的路径去掉 `.lnk` 后缀，`target`/`args`/`workdir` 取自 .lnk 属性，空字段省略，`scope` 按导出根）
- 汇总清单给用户过目确认后写入 `items`，再走 Steps 收敛
