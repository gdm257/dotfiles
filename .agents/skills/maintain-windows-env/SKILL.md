---
name: maintain-windows-env
description: 维护 Windows 环境变量（用户级/系统级）：新增、修改、删除变量，PATH 等增删单段。当用户提到环境变量、env var、PATH 追加/移除、JAVA_HOME 之类变量取值时触发。
---

# Maintain Windows env

环境变量的唯一真身是 `manifests/windows-env.yaml`（repo 根相对路径）：改清单，再跑 receiver 收敛，不要直接改注册表。

## Steps

1. 编辑 `manifests/windows-env.yaml` 的 `items`：按下方字段表增改条目。删除 = 把该条 `state: absent` 保留为墓碑，不要整行移除。
2. 仓库根运行 `task manifests:env:apply`，退出码 0 即收敛完成；system scope 在非管理员终端会 exit 1 并提示 administrator required，属预期，让用户换提权终端重跑。
3. 按 Angular 规范提交，如 `feat(manifest): set JAVA_HOME`。

## item 字段

`{ kind: env-var, name, value, mode, scope, state }`，`kind` 恒为 `env-var`

- `mode`：`set`（默认，全值覆盖）/ `prepend` / `append`（单段合并，receiver 保证 exactly-once）
- `scope`：`user`（默认）/ `system`（需管理员）
- `state`：`present`（默认）/ `absent`（删值，墓碑）
- value 含 `%` 自动写 REG_EXPAND_SZ，无需声明类型；PATH 始终 ExpandString
- `items` 按 name 字母序排列

## 自动找 items

用户没点名具体条目、清单缺项或要求「把现有配置收进来」时，按序收集：先取会话上下文里用户提到的变量，再导出系统现状补全。

user 级导出（name=raw value，不展开）：

```powershell
$k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment'); $k.GetValueNames() | ForEach-Object { "$_=" + $k.GetValue($_,'',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
```

system 级把 `CurrentUser` 换 `LocalMachine`，子键 `SYSTEM\CurrentControlSet\Control\Session Manager\Environment`（读不需管理员）。

导出为空时先用 `reg query HKCU\Environment` 交叉验证再下结论：注册表 API 在受限终端会静默返回空。

过滤与转换：

- 系统自带的 `TEMP`、`TMP`、`OneDrive` 与空值不收；`PATH` 默认不收（installer 会追写，钉死全值易抖动），用户点名才以 `set` 收全值
- 其余每条 → `{ kind: env-var, name, value }`；值含 `%` 原样保留
- 汇总清单给用户过目确认后写入 `items`，再走 Steps 收敛

