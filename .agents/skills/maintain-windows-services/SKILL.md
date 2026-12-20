---
name: maintain-windows-services
description: 维护 Windows 服务档位：把服务设为禁用、手动、自动或延迟自动并持久化。当用户提到服务、service、开机服务、禁用某服务、sc config 时触发。
---

# Maintain Windows services

服务档位的唯一真身是 `manifests/windows-services.yaml`（repo 根相对路径）：改清单，再跑 receiver 收敛，不要手动 services.msc 或 `sc config`。

## Steps

1. 编辑 `manifests/windows-services.yaml` 的 `items`：按下方字段表增改条目。
2. 仓库根运行 `task manifests:service:apply`，退出码 0 即收敛完成；非管理员终端会 exit 1 并提示 administrator required，属预期，让用户换提权终端重跑。收敛写注册表 Start 值，正在运行的服务到下次启动才受影响，属预期。
3. 按 Angular 规范提交，如 `feat(manifest): disable PDD service`。

## item 字段

`{ kind: windows-service, name, state }`，字段恰为这三个：

- `name`：服务名（`sc qc` / Get-Service 的 Name，非 DisplayName；DisplayName 会本地化改名，不用）
- `state`：`disabled` / `manual` / `automatic` / `automatic-delayed`，必填；没有 present/absent——不想管的服务不声明
- 不创建不删除服务本体：服务未注册时 apply fail-fast，属于安装器先装好、清单只管档位；软件卸载后把条目整行移除
- 无 `scope` 字段：服务档位是纯机器级
- `items` 按 name 字母序排列

## 自动找 items

用户没点名具体服务时，按序收集：先取会话上下文里用户提到的程序名对应的服务，再导出现状给用户挑。

```powershell
Get-Service | Where-Object { $_.StartType -eq 'Automatic' } | Sort-Object Name | Format-Table Name,DisplayName,StartType,Status -AutoSize
```

- WinDefend 等受保护服务改档位会被系统拒绝并使 apply 失败，属预期：不要绕过，把该条目移除或让用户关闭对应保护
- 汇总清单给用户过目确认后写入 `items`，再走 Steps 收敛
