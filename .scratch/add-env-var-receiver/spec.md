Status: ready-for-agent

# env-var receiver：基于 manifest items 的 Windows 环境变量声明式管理

## Problem Statement

Windows 环境变量目前散落三处且互不协调：registry/env-scoop.reg 是静态 HKCU 导出（遗留快照，非声明式）；dotfiles/.profile 只管 POSIX 侧；registry:set 只收敛 HKLM 普通注册表值，语义不适配环境变量（无 user/system scope、无 PATH 类合并需求、不广播）。环境变量没有可重跑收敛的 source of truth。

## Solution

沿用现有 Manifest/Receiver 体系：新增 kind `env-var` 的 manifest items 声明环境变量期望状态，新增 receiver `env:apply` 幂等收敛 HKCU/HKLM Environment 值。正常变量直接全值声明（mode set）；PATH 类变量声明单段并指定合并方向（mode prepend/append），receiver 内化 `setx PATH %PATH%;x` 类合并效果且不重复累积。

## User Stories

1. As a 用户, I want 在 manifest 中声明用户级环境变量的全值, so that 重跑即拉回声明值（漂移修复）。
2. As a 用户, I want 声明系统级（HKLM）环境变量, so that 机器级变量同样声明式收敛。
3. As a 用户, I want 声明 PATH 的一段并指定 prepend/append, so that 该段恰好出现一次且位于声明位置，其余段（含 scoop 等外部管理者写入的）不动。
4. As a 用户, I want 重跑不产生重复累积, so that 裸 setx PATH %PATH%;x 式的拼接膨胀不会发生。
5. As a 用户, I want 值变更后新进程立即拿到新值, so that 不必注销重登。
6. As a 用户, I want 声明 absent 删除环境变量, so that 卸载声明与安装声明对称。
7. As a 用户, I want 从 PATH 摘掉一段但不毁掉整个 PATH, so that 移除单段的镜像场景可声明。
8. As a 用户, I want 非管理员运行 system scope 时得到清晰失败提示, so that 我知道需要管理员终端重跑。
9. As a 用户, I want receiver 幂等, so that 我可以放心反复运行。

## Implementation Decisions

- kind 为 `env-var`；receiver 为 `env:apply`（单向 apply，absent 语义在同一 receiver 内分支，不设方向专用 receiver：环境变量的「卸载」只是删值/摘段，无独立命令族）。
- item schema（开放字段由 receiver 解释，遵守 manifest-v2-schema）：
  - `name`（必填）：变量名；
  - `value`：set/prepend/append 模式下的全值或声明段；state present 必填，state absent 且 mode set 时不需要（删整值），state absent 且 mode prepend/append 时必填（要摘的段）；
  - `scope`（可选，默认 `user`）：`user`（HKCU Environment）或 `system`（HKLM Environment）；
  - `mode`（可选，默认 `set`）：`set` 全值收敛 / `prepend` 头部插段 / `append` 尾部插段；
  - `state`（可选，默认 `present`）：`present` / `absent`，值域由本 receiver 定义并响亮拒绝未知值（manifest-item-state 家族契约）。
- 写入机制：PowerShell `[Environment]::SetEnvironmentVariable(name, value, 'User'|'Machine')`。不用 setx（1024 字符截断、不保证类型）；不用裸 reg add（不广播）。该方法写入即广播 WM_SETTINGCHANGE，满足新进程取新值。
- 值类型自动推断，无显式 type 字段：值含 `%` 或 name 为 `Path` 时以 REG_EXPAND_SZ 收敛，否则 REG_SZ；与现值类型不一致时以推断类型为准拉回。若 .NET 方法不能保证类型，实现降级为 registry API 直写 + 手动 SendMessageTimeout 广播。
- prepend/append 收敛语义（exactly-once at declared position）：以 `;` 切分现值，摘除与声明段全等（大小写不敏感比较，Windows 语义）的所有出现，再插入到头部/尾部重组写回。变量不存在视现值为空。段的位置不受控（被外部挪走、重复）均由重跑拉回。
- 不跨 scope 合并：生效 PATH = system Path + user Path（登录时拼接），prepend/append 只作用于自身 scope 的值。
- absent 删除粒度分模式：`mode: set` + absent → 删整个值（value 传 null）；`mode: prepend|append` + absent → 仅从现值摘除声明段，其余段保留；变量本身不存在即成功（墓碑条目重跑无害）。
- 收敛目标与现值一致时跳过写入（不触发广播）；不一致才写。
- system scope 提权检查沿用 acl:apply 模式（`net session`，非管理员响亮失败并提示重跑）；user scope 无需提权。
- 幂等方式：set 读-比-写（跳过无变更写）；prepend/append 必须读现值计算目标，天然读-比-写。
- 工具链遵守 ADR-0001 零依赖：powershell 为 ADR 允许的例外命令。
- 清单文件 `manifests/env.yaml`（初始 `items: []`，数据由用户后续填充）；顶层 wrapper 任务 `manifests:env:apply`，platforms 限 windows，CALLS 路由 `env-var=env:apply`。
- receiver 完全对齐既有 receiver 模板：`ITEM_JSON` 单通道输入、kind 自验证、FAIL_LOG 与 continue_on_error 包装。
- 不迁移 registry/env-scoop.reg 的存量值：本 change 纯机制，该文件维持现状，归属后续另行决定。

## Testing Decisions

- 测试缝复用 `fixtures/manifest-dispatch/` 现有体系：新增 env-var 的 fixture 与断言，沿用 check-dispatch.sh / check-receivers.sh 的自验脚本模式（shell 断言，不引新依赖）。
- 只测外部行为：item 经 dispatch 路由到 env:apply 后的命令拼装与失败分支（非法 mode/scope/state、system 非管理员、absent 缺 value），不测模板内部实现。
- 真实注册表写入、类型推断、广播生效（新进程取新值）不进 fixture，作为实现 ticket 中的一次性手工验收步骤。

## Out of Scope

- 迁移 env-scoop.reg 存量值为 manifest items（明确不迁移）。
- POSIX 侧环境变量（.profile 保持现状）。
- 跨 system+user 的合并视图声明。
- dry-run 机制（现有体系无先例，本次不新增）。
- 自动提权（gsudo / -Verb RunAs）。
- REG_MULTI_SZ 等非字符串类型（环境变量无此需求）。

## Further Notes

- 共识来自 grill-with-docs 会话：Q1–Q13 逐轮确认，关键裁决为单 kind + scope/mode 字段、exactly-once at declared position、absent 分粒度删除、SetEnvironmentVariable 写入、不迁移存量。
- 与 registry-set 的关系：互补而非替代。HKLM 普通注册表值走 registry-value；环境变量（HKCU/HKLM Environment 专用语义）走 env-var。
