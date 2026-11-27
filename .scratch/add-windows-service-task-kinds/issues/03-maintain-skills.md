# 03: maintain-windows-services / maintain-windows-tasks skills

**What to build:** 两个 agent skill，各教「为一个服务 / 计划任务加 manifest item → 运行 apply 验证 → 提交」的流程，含 item 字段说明与空导出交叉检查，结构沿用 maintain-windows-startup 先例。

**Blocked by:** 01, 02（字段语义冻结后再写文档）

**Status:** ready-for-agent

- [x] 两个 SKILL.md 落地，字段说明与 receiver 校验一致
- [x] 排序 / 空 manifest 交叉检查等惯例与 startup skill 对齐
