---
name: maintain-windows-startup
description: 维护 Windows 登录启动项：把程序加开机自启（Startup 快捷方式或 Run/RunOnce 注册表值）、改参数、移除自启。当用户提到开机自启、启动项、startup、登录时运行某程序时触发。

# Maintain Windows startup

启动项的唯一真身是 `manifests/windows-startup.yaml`（repo 根相对路径）：改清单，再跑 receiver 收敛，不要手动放 .lnk 或改注册表。

## Steps

1. 编辑 `manifests/windows-startup.yaml` 的 `items`：按下方字段表增改条目。移除自启 = `state: absent` 保留为墓碑，不要整行移除。
2. 仓库根运行 `task manifests:startup:apply`，退出码 0 即收敛完成；system scope 在非管理员终端会 exit 1 并提示 administrator required，属预期，让用户换提权终端重跑。
3. 按 Angular 规范提交，如 `feat(manifest): auto-start WezTerm`。

## item 字段

两种 `kind`，二选一：

- 快捷方式 `{ kind: startup-shortcut, name, target, args, workdir, scope, state }`：放 Startup 文件夹的 .lnk，`name` 自动补 `.lnk` 后缀，`target` 支持 `%VAR%` 展开（不存在会报错），`args`/`workdir` 可选
- 注册表值 `{ kind: startup-run, name, value, once, scope, state }`：写 Run（默认）或 RunOnce（`once: true`，下次登录跑一次后由系统清除）的完整命令行

- `state`：`present`（默认）/ `disabled`（条目保留不自启，写 `StartupApproved` 禁用标记，Windows 设置里显示已禁用；不声明 value/target 则只管标记不动 Run 值/.lnk，适用于收编系统或第三方启动项的禁用态；仅 user scope）/ `absent`（删 .lnk 或删值，墓碑）
- `state`：`present`（默认）/ `disabled`（条目保留不自启，写 `StartupApproved` 禁用标记，Windows 设置里显示已禁用；仅 user scope）/ `absent`（删 .lnk 或删值，墓碑）
- `items` 按 name 字母序排列

## 自动找 items

用户没点名具体条目、清单缺项或要求「把现有自启收进来」时，按序收集：先取会话上下文里用户提到的程序，再导出系统现状补全。

Startup 文件夹（user 级）：

```powershell
$sh=New-Object -ComObject WScript.Shell; Get-ChildItem ([Environment]::GetFolderPath('Startup')) -Filter *.lnk | ForEach-Object { $s=$sh.CreateShortcut($_.FullName); "{0} -> {1} {2} | {3}" -f $_.BaseName,$s.TargetPath,$s.Arguments,$s.WorkingDirectory }
```

Run/RunOnce 值（user 级）：

```powershell
foreach($p in 'Run','RunOnce'){ $k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Software\\Microsoft\\Windows\\CurrentVersion\\$p"); if($k){ $k.GetValueNames() | ForEach-Object { "$p`:$($_)=" + $k.GetValue($_) } } }
```

system 级分别换 `GetFolderPath('CommonStartup')` 与 `LocalMachine`（读不需管理员）。

导出为空时先用 `reg query` 交叉验证对应键再下结论：注册表 API 在受限终端会静默返回空。

过滤与转换：

- 系统与预装自带的条目不收：`desktop.ini`，以及 SecurityHealth、Microsoft Edge*、OneDrive 等 Windows/厂商默认项；拿不准的列为待定让用户判
- Startup 的 .lnk → `startup-shortcut`（`name` 取 BaseName，`target`/`args`/`workdir` 取自 .lnk 属性，空字段省略）
- Run/RunOnce 的值 → `startup-run`（`name` 取值名，`value` 取整行命令；RunOnce 加 `once: true`）
- 汇总清单给用户过目确认后写入 `items`，再走 Steps 收敛

