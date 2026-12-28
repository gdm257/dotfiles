---
name: maintain-windows-tasks
description: 维护 Windows 计划任务档位：把任务设为禁用或启用并持久化。当用户提到计划任务、任务计划程序、scheduled task、schtasks、禁用某任务时触发。
---

# Maintain Windows scheduled tasks

任务档位的唯一真身是 `manifests/windows-tasks.yaml`（repo 根相对路径）：改清单，再跑 receiver 收敛，不要手动任务计划程序或 `schtasks /Change`。

## Steps

1. 编辑 `manifests/windows-tasks.yaml` 的 `items`：按下方字段表增改条目。
2. 仓库根运行 `task manifests:task:apply`，退出码 0 即收敛完成；system scope 在非管理员终端会 exit 1 并提示 administrator required，属预期，让用户换提权终端重跑；user scope 无需提权。
3. 按 Angular 规范提交，如 `feat(manifest): disable GoogleUpdate task`。

## item 字段

`{ kind: windows-task, name, state, scope }`：

- `name`：完整路径名（如 `\Google\GoogleUpdateTaskMachineUA`，根任务可不带前导反斜杠）；任务计划程序里的显示树路径即此
- `state`：`disabled` / `enabled`，必填；没有 present/absent——不想管的任务不声明
- `scope`：`system`（默认，机器级操作，需管理员）/ `user`（以当前用户身份操作，无需提权；任务 store 无机器/用户隔离，scope 只决定身份与提权要求）
- 不创建不删除任务本体：任务路径不存在时 apply 告警跳过，条目保留；任务的触发器、动作、运行身份（principal）是任务内容，收敛原样保留，不归本清单管
- `items` 按 name 字母序排列

## 自动找 items

用户没点名具体任务时，导出现状给用户挑：

```powershell
Get-ScheduledTask | Where-Object { $_.State -eq 'Disabled' } | Sort-Object TaskPath,TaskName | Format-Table TaskPath,TaskName,State -AutoSize
```

- 软件更新重置已声明任务的档位属预期输入，下次 apply 自动拉回，不需要额外处理
- 汇总清单给用户过目确认后写入 `items`，再走 Steps 收敛
