Status: ready-for-agent

# startup receiver：基于 manifest items 的 Windows 启动项声明式管理

## Problem Statement

启动项目前没有声明式 source of truth：Startup 文件夹的快捷方式靠手工增删；Run/RunOnce 注册表值散落在手工操作与遗留快照中。既有 receiver 各自不适配：registry:set 仅 HKLM、只写不删、无 user/system scope；logon-task 覆盖的是计划任务机制，不是 shell 登录启动入口。启动项无法重跑收敛、无法声明删除。

## Solution

沿用现有 Manifest/Receiver 体系：manifest items 以 kind `startup-shortcut`（Startup 文件夹快捷方式）与 `startup-run`（Run/RunOnce 注册表值）声明启动项期望状态，新增 receiver `startup:apply` 幂等收敛。scope 分 user/system 两档（默认 user）；state absent 与 present 对称（删 .lnk / 删 Run 值）。

## User Stories

1. As a 用户, I want 在 manifest 中声明一条 Startup 文件夹快捷方式（目标、参数、工作目录）, so that 重跑即拉回声明状态（漂移修复）。
2. As a 用户, I want 声明一条 Run 注册表值（完整命令行）, so that 启动项与 shell 启动语义对齐且可收敛。
3. As a 用户, I want 声明 RunOnce 而非 Run, so that 下次登录只执行一次的入口也可声明。
4. As a 用户, I want 声明系统级（所有用户）启动项, so that 机器级入口同样声明式收敛。
5. As a 用户, I want 非管理员运行 system scope 时得到清晰失败提示, so that 我知道需要管理员终端重跑。
6. As a 用户, I want 声明 absent 删除启动项, so that 卸载声明与安装声明对称。
7. As a 用户, I want 重跑幂等且不重复写入, so that 我可以放心反复运行。
8. As a 用户, I want 快捷方式 target 不存在时直接失败, so that 拼错路径不会产生死快捷方式。
9. As a 用户, I want Run 值中的 %VAR% 引用以 REG_EXPAND_SZ 保留, so that 引用可展开且不被提前求值。
10. As a 用户, I want 一个 receiver 统一接两个 kind, so that 启动项语义集中在一处而非分散多个 receiver。

## Implementation Decisions

- 两个 kind 路由到同一 receiver `startup:apply`（apply 单向，absent 在同 receiver 内分支）：`startup-shortcut` 与 `startup-run`；CALLS 声明两条 `startup-shortcut=startup:apply, startup-run=startup:apply`。
- startup-shortcut item schema：`name`（必填，.lnk 文件名，不带 .lnk 后缀时自动补）、`target`（必填，可执行文件路径，含 % 时按展开后路径校验存在性，不存在响亮失败）、`args`（可选）、`workdir`（可选）；`scope`（默认 user：用户 Startup 文件夹；system：所有用户 Startup 文件夹）、`state`（默认 present）。
- 快捷方式经 WScript.Shell COM 创建/收敛 .lnk；目标路径存在同名非 .lnk 文件时响亮失败；已存在同名 .lnk 时按声明字段收敛覆盖。
- startup-run item schema：`name`（必填，Run 值名）、`value`（present 必填，完整命令行字符串）、`once`（可选，默认 false，true 时写 RunOnce 键）；同 scope/state 字段。
- 注册表路径固定为 Software\\Microsoft\\Windows\\CurrentVersion\\Run（或 RunOnce）；读写经 PowerShell registry API（SetValue/DeleteValue），读侧原样读取（DoNotExpandEnvironmentNames）保 %VAR% 引用比较；值含 % 时写 REG_EXPAND_SZ，否则 REG_SZ。不使用 [Environment]::SetEnvironmentVariable（会展开 REG_EXPAND_SZ）。
- 写入即时生效依赖登录时 shell 读取，无需广播；与现值一致时跳过写入。
- system scope 提权检查沿用 env:apply / acl:apply 模式（net session，非管理员响亮失败提示管理员终端重跑）；user scope 无提权。
- 清单文件 `manifests/startup.yaml`（初始 items: []）；顶层 wrapper 任务 `manifests:startup:apply`，platforms 限 windows。
- receiver 对齐既有 receiver 模板：ITEM_JSON 单通道输入、kind 自验证（两个合法值）、FAIL_LOG 与 continue_on_error 包装。
- 不迁移任何存量：system-oobe.yaml 的 logon-task 条目、registry/*.reg、既有 Startup 文件夹内容维持现状。GLOSSARY.md 已增补 Startup Item 词条（与 logon-task 划界）。
- 工具链遵守 ADR-0001 零依赖：powershell / WScript.Shell COM 均为 Windows 自带。

## Testing Decisions

- 测试缝复用 fixtures/manifest-dispatch/ 现有体系：新增 startup-shortcut / startup-run 的 fixture 与 --dry 断言，沿用 check-dispatch.sh / check-receivers.sh 自验脚本模式（shell 断言，不引新依赖）。
- 只测外部行为：item 经 dispatch 路由到 startup:apply 后的命令拼装与失败分支（非法 kind/scope/state、target 缺失、present 缺 value、非 .lnk 冲突、system 非管理员），不测模板内部实现。
- 真实 .lnk 创建、注册表写入、登录可见性不进 fixture，作为独立 ticket 的一次性手工验收。

## Out of Scope

- 迁移存量启动项（logon-task 条目、.reg 文件、已有 Startup 快捷方式）。
- Startup Approved（禁用态持久化）。
- 快捷方式 icon、快捷键、窗口样式字段。
- 自动提权（gsudo / -Verb RunAs）。
- POSIX 侧自启动。
- 计划任务机制（logon-task 已覆盖）。

## Further Notes

- 共识来自 grill-with-docs 会话两轮共 10 问逐条确认，关键裁决为单 receiver 双 kind、scope 与 env:apply 对齐、absent 对称删除、target fail-fast、零迁移。
- 与 registry-set、logon-task 的关系：三者互补。HKLM 普通注册表值走 registry-value；计划任务机制走 logon-task；shell 登录启动入口（Startup 文件夹 + Run/RunOnce）走本 change 的两个 kind。
