# Spec Delta

## Purpose

通过 env-var kind 的 manifest items 声明式收敛 Windows 用户级（HKCU）与系统级（HKLM）环境变量：全值 set、PATH 类段级 prepend/append（exactly-once at declared position）、分粒度 absent 删除，写入经广播即时生效。

## ADDED Requirements

### Requirement: env-var 路由与 receiver 契约

kind 为 `env-var` 的 item SHALL 经 manifest dispatch 路由到 `env:apply` receiver；receiver SHALL 遵守既有 receiver 契约（ITEM_JSON 单通道输入、kind 自验证、FAIL_LOG 与 continue_on_error 包装）。`scope` 缺省 `user`、`mode` 缺省 `set`、`state` 缺省 `present`；三者值域外的声明 SHALL 响亮失败，不静默跳过。

#### Scenario: dispatch 路由 env-var

- **WHEN** manifest 含 `{kind: env-var, name: X, value: V}` 且顶层任务声明 CALLS `env-var=env:apply`
- **THEN** 该 item 被路由到 env:apply，其余 kind 不受影响

#### Scenario: 值域外响亮失败

- **WHEN** item 声明 `scope: machine` 或 `mode: merge` 或 `state: removed`
- **THEN** receiver 响亮失败并指出该值，不执行任何写入

#### Scenario: kind 不匹配响亮失败

- **WHEN** env:apply 收到 kind 非 env-var 的 item
- **THEN** receiver 响亮失败，不执行任何命令

### Requirement: set 全值收敛

`mode: set` 且 state present 时 item SHALL 声明完整值；receiver 将该 scope 的注册表值收敛为声明值。幂等：值已是声明值时无变更发生；值被手动改掉后重跑 MUST 拉回声明值（与 registry-set 同语义）。

#### Scenario: 首次写入与漂移拉回

- **WHEN** 目标变量不存在或与声明不一致
- **THEN** receiver 写为声明值

#### Scenario: 幂等重跑

- **WHEN** 值已是声明值时重跑
- **THEN** 无写入发生，不触发广播

### Requirement: prepend/append 段级收敛

`mode: prepend|append` 时 item 的 `value` SHALL 为单个声明段。receiver 以 `;` 切分现值，摘除与声明段全等（大小写不敏感比较）的所有出现，再插入头部/尾部重组写回；变量不存在视现值为空。该段在结果中 SHALL 恰好出现一次且位于声明位置；其余段（含 manifest 未声明的外部段）MUST NOT 被修改或重排。prepend/append SHALL 仅作用于 item 自身 scope 的注册表值，MUST NOT 跨 user/system 合并。

#### Scenario: 首次 prepend

- **WHEN** 变量不存在，item 声明 `{name: Path, value: D:\bin, mode: prepend, scope: user}`
- **THEN** user Path 收敛为以 `D:\bin` 开头的值

#### Scenario: 重复累积被拉回

- **WHEN** 现值含声明段两次（外部裸拼接导致）
- **THEN** 重跑后该段恰好一次且位于声明位置，其余段不动

#### Scenario: 外部段不触碰

- **WHEN** 现值含 manifest 未声明的段（如 scoop 写入的）
- **THEN** 收敛后该段仍在结果中且相对顺序不变

### Requirement: absent 分粒度删除

`state: absent` 且 `mode: set` 时 receiver SHALL 删除该 scope 的整个变量值（item 无需 value）；`mode: prepend|append` 时 item 的 `value` SHALL 为要摘除的段，receiver 仅从现值摘除该段（全等比较、摘净所有出现），其余段保留。变量本身不存在时 SHALL 判成功（墓碑条目重跑无害）。

#### Scenario: 删整值

- **WHEN** item 声明 `{kind: env-var, name: X, state: absent}` 且变量存在
- **THEN** 该变量从注册表删除

#### Scenario: 摘单段保 PATH

- **WHEN** item 声明 `{kind: env-var, name: Path, value: D:\bin, state: absent, mode: prepend}` 且 user Path 含该段
- **THEN** 该段被摘除，其余段保留

#### Scenario: 墓碑幂等

- **WHEN** state absent 的目标变量不存在，重跑
- **THEN** 判成功，不报错

### Requirement: 写入机制、类型与广播

receiver SHALL 经 PowerShell registry API（OpenSubKey/SetValue/DeleteValue）读写目标 scope：读侧 MUST 用 DoNotExpandEnvironmentNames 原样读取（保住现值中的 %VAR% 引用），写侧按推断类型 SetValue。不使用 setx（1024 字符截断）、不使用裸 reg add（不广播）、不使用 `[Environment]::SetEnvironmentVariable`（读侧会展开 REG_EXPAND_SZ、且不保证写入类型）。实际写入时 SHALL 手动广播 WM_SETTINGCHANGE（SendMessageTimeout），新开进程取到新值；收敛目标与现值一致时 MUST 跳过写入（不广播）。值类型 SHALL 自动推断：值含 `%` 或 name 为 `Path` 时以 REG_EXPAND_SZ 收敛，否则 REG_SZ。

#### Scenario: 广播生效

- **WHEN** 某次收敛实际写入新值
- **THEN** 新开进程读到新值，无需注销重登

#### Scenario: 可展开类型

- **WHEN** 声明值含 `%USERPROFILE%` 类引用
- **THEN** 写入为 REG_EXPAND_SZ，引用可展开

### Requirement: system scope 提权

`scope: system` 写入 HKLM 需要管理员：receiver SHALL 沿用既有提权检查（非管理员响亮失败并提示从管理员终端重跑）；`scope: user` 无提权要求。提权检查失败 SHALL 经既有容错机制处理（FAIL_LOG / continue_on_error）。

#### Scenario: 非管理员响亮失败

- **WHEN** system scope item 在非管理员终端收敛
- **THEN** receiver 响亮失败并提示用管理员重跑，不静默跳过
