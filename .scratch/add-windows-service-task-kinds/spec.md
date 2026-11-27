# Spec: add-windows-service-task-kinds

Status: ready-for-agent

## Problem Statement

Windows 上的服务（services）与计划任务（scheduled tasks）的启停档位目前只能手工管理（services.msc / 任务计划程序 / sc schtasks 命令）。这些档位属于机器状态，重装系统、软件更新或第三方 installer 重置后会漂移，而 manifest 体系只能拉回已收编的资源。与 startup 档位不同，这两类资源有真实的系统级档位（服务 Start 值、任务 Enabled 标志），却没有对应的 kind 与 receiver，无法声明式收敛。

## Solution

为 manifest 体系新增两个 Kind：`windows-service` 与 `windows-task`，分别由新增 receiver `service:apply` 与 `task:apply` 接收。语义为白名单档位收敛：只拉回 manifest 声明的 item 的档位，未声明的资源完全不碰。

- 服务档位值域：`disabled` | `manual` | `automatic` | `automatic-delayed`
- 任务档位值域：`disabled` | `enabled`
- 任务支持 `scope: user | system`（缺省 system）；服务无 scope 字段（纯机器级）

## User Stories

1. As a dotfiles owner, I want 在 manifest 中声明一个服务为 disabled, so that 第三方软件更新重置档位后下次 apply 自动拉回
2. As a dotfiles owner, I want 把一个计划任务声明为 disabled, so that 软件自带的更新任务不再被它的 updater 静默重新启用
3. As a dotfiles owner, I want 服务的 automatic / manual / automatic-delayed 档位可声明, so that 按需启动的服务不用逐台机器手工调
4. As a dotfiles owner, I want 只管理我声明的资源（白名单）, so that 系统自带的几百个服务与任务不被 manifest 误伤
5. As a dotfiles owner, I want 资源本体不被创建或删除, so that 不与安装器的自我修复对抗（吸取 Run 键 HKLM 值的教训）
6. As a dotfiles owner, I want 声明的资源不存在时 apply 响亮失败, so that manifest 不会默默变成谎言
7. As a dotfiles owner, I want 受保护服务（如 WinDefend）修改被拒时整次 apply 失败, so that 我能立刻知道某条声明做不到而不是被静默跳过
8. As a dotfiles owner, I want 计划任务区分 user 与 system 层, so that 每用户注册的任务也能被声明管理
9. As a dotfiles owner, I want 服务名与任务路径名作为 item 身份, so that DisplayName 本地化改名不影响收敛
10. As a dotfiles owner, I want 两个空 manifest 文件先落地, so that item 遇到一个收编一个
11. As a dotfiles owner, I want 新增两个 skill 教我如何收编 item, so that 未来会话不用重新摸索加 item 的流程

## Implementation Decisions

- 新增 Kind：`windows-service`（无 scope 字段）与 `windows-task`（`scope: user | system`，缺省 system）
- 新增 Receiver：`service:apply` 与 `task:apply`，落在现有 receivers 集中（与 `startup:apply` 同层）
- 服务的档位值域恰为 `disabled` | `manual` | `automatic` | `automatic-delayed`；任务的恰为 `disabled` | `enabled`；未知值响亮失败
- 不支持 `absent`（不 sc delete / schtasks /delete）与 `present`：kind 只拥有档位不拥有本体；「不想管」= 不声明
- 资源不存在（服务未注册 / 任务路径未找到）时 fail-fast，不静默创建
- 任务的运行身份（principal，SYSTEM / 用户等）是任务内容，不属于管理层字段，收敛时原样保留
- 与既有 `logon-task` kind 正交并存：logon-task 拥有任务本体（创建），windows-task 只拥有既有任务的档位
- 第三方更新重置档位属预期输入，下次 apply 拉回，不报警
- 新 manifest：`manifests/windows-services.yaml` 与 `manifests/windows-tasks.yaml`，首批为空
- 新 skill：`maintain-windows-services` 与 `maintain-windows-tasks`，结构沿用 maintain-windows-startup 先例

## Testing Decisions

- 测试 seam 沿用 `fixtures/manifest-dispatch/check-receivers.sh`：对 mock receiver 声明的 item 做「应产生的命令片段 / 应失败的字段组合」断言，只测外部行为（fail 消息、命令拼装），不测内部实现
- 两个新 receiver 各加一个断言块：值域校验、name/scope 必填校验、档位命令拼装（disabled / automatic-delayed 的 DelayedAutoStart 组合等）
- 先例：startup receiver 的 marker-only 断言块

## Out of Scope

- 创建 / 删除服务或计划任务本体（absent）
- 全量审计系统服务与任务基线（system-audit 已有职能）
- 任务 principal / 触发器 / 动作内容的声明管理
- 服务的 scope 分层（不存在真实分层）
- Boot / System 级驱动服务（Start=0/1）的管理

## Further Notes

- 服务档位收敛需要管理员权限；无提权时失败即失败，由调用侧承担
- `automatic-delayed` 对应 Start=2 加 DelayedAutoStart=1 的组合档位
