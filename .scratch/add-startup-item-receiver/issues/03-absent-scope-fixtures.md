# 03: absent 对称删除与路由集成

**What to build:** `state: absent` 语义：startup-shortcut 删除目标文件夹中的该 .lnk；startup-run 删除 Run/RunOnce 键中的该值（按 name）。目标不存在判成功（墓碑重跑无害）。routing fixture 覆盖双 kind 混合清单。

**Blocked by:** 01, 02

**Status:** done

## Comments

- [x] absent + startup-shortcut：删除 .lnk；文件不存在判成功
- [x] absent + startup-run：删除该值；值不存在判成功
- [x] absent 不需要 value/target 字段（有也不报错）
- [x] routing fixture：混合清单（startup-shortcut + startup-run + 其他 kind）经 dispatch 正确分派，check-dispatch.sh 场景计数与摘要更新
- [x] check-receivers.sh 最终 receiver 循环纳入 startup:apply

- 实施备注：真机删除与墓碑重跑均 exit 0；dispatch 32 场景、receivers 全 receiver 前置/FAIL_LOG 循环含 startup:apply 全绿
