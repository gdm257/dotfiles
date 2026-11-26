# 01: env:apply receiver 骨架与 set mode 端到端

**What to build:** 一个 `{kind: env-var, name: X, value: V}`（user scope、mode set）的 item，经 `task manifests:env:apply` 端到端跑通：dispatch 按 kind 路由到新 receiver `env:apply`，receiver 完成 kind 自验证、scope/mode/state 值域校验、value 必填校验，用 PowerShell `[Environment]::SetEnvironmentVariable` 收敛到声明值，失败走 FAIL_LOG / continue_on_error 包装。

**Blocked by:** None (can start immediately)

**Status:** done

## Comments

- [x] receiver 对齐既有模板：`ITEM_JSON` 输入、kind 非 env-var 响亮失败、FAIL_LOG 包装
- [x] `scope` 缺省 user；非 user/system 响亮失败
- [x] `mode` 缺省 set；非 set/prepend/append 响亮失败
- [x] `state` 缺省 present；非 present/absent 响亮失败
- [x] state present 时 value 缺失响亮失败
- [x] user scope 写入收敛；与现值一致时跳过写入
- [x] `scope: system` 非管理员响亮失败并提示用管理员重跑（net session 检查）
- [x] 值类型推断：值含 `%` 或 name 为 Path → REG_EXPAND_SZ，否则 REG_SZ；SetEnvironmentVariable 读侧会展开 REG_EXPAND_SZ（会毁掉 %VAR% 引用）且不保证写入类型，走降级路径：registry API 原始读 + 直写 + SendMessageTimeout 广播
- [x] `manifests/env.yaml`（items: []）、顶层 wrapper 任务 `manifests:env:apply`（platforms 限 windows，CALLS `env-var=env:apply`）就位
- [x] fixtures 新增 env-var set-mode 用例并纳入自验脚本

- 实施备注：真机冒烟通过（HKCU DSH_ENV_FIXTURE set/类型/幂等）；system 非提权 201 拒绝。类型降级为 spec 预留路径，非偏差
