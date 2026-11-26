# 01: startup:apply receiver 骨架与 startup-shortcut 端到端

**What to build:** 一个 `{kind: startup-shortcut, name: X, target: T}`（user scope、state present）的 item，经 `task manifests:startup:apply` 端到端跑通：dispatch 按 kind 路由到新 receiver `startup:apply`，receiver 完成 kind 自验证（startup-shortcut/startup-run 两值域）、scope/state 值域校验、target 必填与存在性校验（含 % 展开后校验）、非 .lnk 同名冲突拒绝，用 WScript.Shell COM 收敛 .lnk 到声明字段，失败走 FAIL_LOG / continue_on_error 包装。

**Blocked by:** None (can start immediately)

**Status:** done

## Comments

- [x] receiver 对齐既有模板：ITEM_JSON 输入、kind 非 startup-shortcut/startup-run 响亮失败、FAIL_LOG 包装
- [x] `scope` 缺省 user（用户 Startup 文件夹）；非 user/system 响亮失败
- [x] `state` 缺省 present；非 present/absent 响亮失败
- [x] name 自动补 .lnk 后缀；目标目录存在同名非 .lnk 文件时响亮失败
- [x] target 缺失响亮失败；含 % 时按展开后路径校验存在性，不存在响亮失败
- [x] 已存在同名 .lnk 时按声明字段收敛覆盖；字段一致时跳过写入
- [x] system scope（所有用户 Startup 文件夹）非管理员响亮失败（net session 检查）
- [x] `manifests/startup.yaml`（items: []）、顶层 wrapper 任务 `manifests:startup:apply`（platforms 限 windows，CALLS `startup-shortcut=startup:apply, startup-run=startup:apply`）就位
- [x] fixtures 新增 startup-shortcut --dry 断言并纳入自验脚本

- 实施备注：真机冒烟通过（HKCU Startup .lnk 创建/属性/幂等/absent/删除后墓碑重跑无害）；同名目录占位时 Save 抛 UnauthorizedAccessException 响亮失败 201、占位不被触碰，行为符合「响亮失败不覆盖」契约
