## Purpose

定义 windows-service / windows-task 两类 item 的档位收敛契约：白名单、只拥有档位不拥有资源本体、值域与失败语义。

## ADDED Requirements

### Requirement: service 档位收敛

windows-service item 的 state 值域 SHALL 恰为 disabled / manual / automatic / automatic-delayed；receiver SHALL 读取服务名（非 DisplayName）定位服务并收敛其 Start 档位，收敛幂等，未知 state SHALL 响亮失败。automatic-delayed SHALL 收敛为 Start=2 且 DelayedAutoStart=1；automatic SHALL 清除 DelayedAutoStart。

#### Scenario: 声明 disabled 的服务被拉回禁用

- **WHEN** apply 运行且服务档位为 automatic
- **THEN** 服务 Start 被收敛为 4（disabled），重跑不再产生变更

#### Scenario: automatic-delayed 组合档位

- **WHEN** apply 运行且声明为 automatic-delayed
- **THEN** 服务 Start 收敛为 2 且 DelayedAutoStart 置 1；再次声明 automatic 时 DelayedAutoStart 被清 0

#### Scenario: 未知 state 响亮失败

- **WHEN** item 声明 state 为值域外的值（含 absent / present）
- **THEN** receiver 失败并指明该 kind 不支持该 state，不静默跳过

### Requirement: task 档位收敛与 scope 分层

windows-task item 的 state 值域 SHALL 恰为 disabled / enabled；item MAY 声明 scope 为 user 或 system，缺省为 system。receiver SHALL 以完整路径名定位任务，user scope SHALL 以当前用户身份收敛且无需管理员，system scope SHALL 要求管理员。任务 store 无机器/用户隔离，scope 只决定操作身份与提权要求。任务的 principal、触发器与动作内容 MUST NOT 被收敛修改。

#### Scenario: 系统任务禁用拉回

- **WHEN** apply 运行且机器级任务被第三方更新重新启用
- **THEN** 任务被再次禁用，收敛幂等

#### Scenario: 每用户任务收敛

- **WHEN** item 声明 scope 为 user 且当前用户存在该每用户任务
- **THEN** 无需管理员即收敛其档位，任务 store 层不区分机器/用户注册

#### Scenario: scope 非法值失败

- **WHEN** item 声明 scope 为 user / system 之外的值
- **THEN** receiver 响亮失败

### Requirement: 只拥有档位不拥有本体

两类 kind SHALL 不支持资源本体的创建与删除；资源不存在（服务未注册或任务路径未找到）时 receiver SHALL 响亮失败。资源存在但档位修改被系统拒绝（如受保护服务）时，apply SHALL 整体失败而非记警告跳过；item 未声明 continue_on_error 时即整次失败，声明了则按仓库 continue_on_error 惯例记入 faillog 继续。

#### Scenario: 声明的服务不存在

- **WHEN** apply 运行且 manifest 声明的服务名未注册
- **THEN** receiver 失败并指明资源不存在，不创建服务

#### Scenario: 受保护服务拒绝修改

- **WHEN** 档位修改因系统保护被拒绝
- **THEN** 整次 apply 失败，其余 item 的结果不掩盖该失败

### Requirement: 档位收敛 declared-only

收敛 SHALL 仅作用于 manifest 声明的 item；未声明的服务与计划任务 MUST NOT 被枚举、修改或报警。第三方更新重置已声明 item 的档位 SHALL 视为预期输入，下次 apply 拉回。

#### Scenario: 未声明资源不受影响

- **WHEN** apply 运行且系统存在大量未声明的服务与任务
- **THEN** 除声明 item 外无任何资源被触碰

#### Scenario: 第三方重置后拉回

- **WHEN** 软件更新将被声明为 disabled 的任务重新启用后再次 apply
- **THEN** 任务被拉回 disabled，不产生额外报警
