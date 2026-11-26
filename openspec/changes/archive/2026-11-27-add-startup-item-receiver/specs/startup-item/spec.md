# Spec Delta

## Purpose

通过 startup-shortcut / startup-run 两个 kind 的 manifest items 声明式收敛 Windows shell 登录启动入口：Startup 文件夹快捷方式与 Run/RunOnce 注册表值，分 user/system 两档 scope，state absent 对称删除。

## ADDED Requirements

### Requirement: 启动项路由与 receiver 契约

kind 为 `startup-shortcut` 或 `startup-run` 的 item SHALL 经 manifest dispatch 路由到 `startup:apply` receiver；receiver SHALL 遵守既有 receiver 契约（ITEM_JSON 单通道输入、kind 自验证、FAIL_LOG 与 continue_on_error 包装）。kind 值域外的 item SHALL 响亮失败。`scope` 缺省 `user`、`state` 缺省 `present`；值域外的声明 SHALL 响亮失败，不静默跳过。

#### Scenario: dispatch 路由双 kind

- **WHEN** manifest 同时含 startup-shortcut 与 startup-run 的 item 且顶层任务声明 CALLS 两条路由到 startup:apply
- **THEN** 两类 item 分别被路由到 startup:apply，其余 kind 不受影响

#### Scenario: 值域外响亮失败

- **WHEN** item 声明 `scope: machine` 或 `state: removed`
- **THEN** receiver 响亮失败并指出该值，不执行任何写入

#### Scenario: kind 不匹配响亮失败

- **WHEN** startup:apply 收到 kind 非 startup-shortcut/startup-run 的 item
- **THEN** receiver 响亮失败，不执行任何命令

### Requirement: startup-shortcut 快捷方式收敛

state present 时 item SHALL 声明 `name`（.lnk 文件名，不带 .lnk 后缀时自动补）、`target`（必填）、可选 `args` 与 `workdir`。receiver SHALL 以 WScript.Shell COM 在 scope 对应的 Startup 文件夹（user 为用户 Startup，system 为所有用户 Startup）创建/收敛 .lnk 到声明字段；已存在同名 .lnk 时按声明值覆盖收敛，字段一致时跳过写入。`target` SHALL 按展开 % 引用后的路径校验存在性，不存在时响亮失败；目标目录存在同名非 .lnk 文件时 SHALL 响亮失败。

#### Scenario: 首次创建与漂移拉回

- **WHEN** 目标 .lnk 不存在，或存在但 target/args/workdir 与声明不一致
- **THEN** receiver 按声明字段重建该 .lnk

#### Scenario: 死快捷方式防御

- **WHEN** target 展开后不存在
- **THEN** receiver 响亮失败，不创建 .lnk

#### Scenario: 非 .lnk 冲突拒绝

- **WHEN** 目标目录存在同名但非 .lnk 的文件
- **THEN** receiver 响亮失败，不覆盖该文件

#### Scenario: 幂等重跑

- **WHEN** .lnk 字段已是声明值时重跑
- **THEN** 无写入发生

### Requirement: startup-run 值收敛

state present 时 item SHALL 声明 `name`（Run 值名）与 `value`（完整命令行字符串，缺失响亮失败）；`once` 缺省 false，true 时目标键 SHALL 为 RunOnce，否则 Run。receiver SHALL 经 PowerShell registry API 在 scope 对应的键收敛该值：读侧 MUST 原样读取（DoNotExpandEnvironmentNames，保 %VAR% 引用）；值含 % 时写 REG_EXPAND_SZ，否则 REG_SZ；与现值一致时跳过写入。

#### Scenario: Run 值写入与拉回

- **WHEN** 目标值不存在或与声明不一致
- **THEN** receiver 写为声明值与推断类型

#### Scenario: RunOnce 选择

- **WHEN** item 声明 `once: true`
- **THEN** 值写入 RunOnce 键而非 Run

#### Scenario: 可展开类型保留

- **WHEN** 声明值含 `%USERPROFILE%` 类引用
- **THEN** 写入为 REG_EXPAND_SZ，原始引用不被提前求值

### Requirement: absent 对称删除

`state: absent` 时：startup-shortcut SHALL 删除 scope 对应 Startup 文件夹中的该 .lnk；startup-run SHALL 删除 Run/RunOnce 键中以 name 命名的值。目标不存在时 SHALL 判成功（墓碑条目重跑无害）。absent 不要求 value/target 字段。

#### Scenario: 删除快捷方式

- **WHEN** item 声明 `{kind: startup-shortcut, name: X, state: absent}` 且 .lnk 存在
- **THEN** 该 .lnk 被删除

#### Scenario: 删除 Run 值

- **WHEN** item 声明 `{kind: startup-run, name: X, state: absent}` 且值存在
- **THEN** 该值从对应键删除

#### Scenario: 墓碑幂等

- **WHEN** state absent 的目标不存在，重跑
- **THEN** 判成功，不报错

### Requirement: system scope 提权

`scope: system`（所有用户 Startup 文件夹 / HKLM Run）写入需要管理员：receiver SHALL 沿用既有提权检查（net session，非管理员响亮失败并提示从管理员终端重跑）；`scope: user` 无提权要求。提权检查失败 SHALL 经既有容错机制处理（FAIL_LOG / continue_on_error）。

#### Scenario: 非管理员响亮失败

- **WHEN** system scope item 在非管理员终端收敛
- **THEN** receiver 响亮失败并提示用管理员重跑，不静默跳过

### Requirement: 零迁移与边界

本 change SHALL NOT 迁移任何存量启动项：system-oobe.yaml 的 logon-task 条目、registry/ 下 .reg 文件、既有 Startup 文件夹内容维持现状。logon-task（计划任务机制）与 Startup Item（shell 登录启动入口）为不同机制，MUST NOT 互相改写。

#### Scenario: 存量不受影响

- **WHEN** manifests/startup.yaml 初始为 items: [] 且 wrapper 运行
- **THEN** 现有 logon-task、registry set 清单与 Startup 文件夹存量内容不发生变化
