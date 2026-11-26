# 02: prepend/append mode 的 exactly-once 收敛

**What to build:** `mode: prepend|append` 的 item：receiver 读现值，以 `;` 切分，摘除与声明段全等（大小写不敏感）的所有出现，插入头部/尾部重组写回；变量不存在视现值为空。

**Blocked by:** 01

**Status:** done

## Comments

- [x] 首次 prepend：现值为空或不含声明段 → 段位于结果头部
- [x] 首次 append：段位于结果尾部
- [x] 幂等重跑：段已恰好一次且位于声明位置 → 无写入（不广播）
- [x] 段重复出现（外部累积）→ 重跑摘到恰好一次并回到声明位置
- [x] 段被挪到其他位置 → 重跑拉回声明位置，其余段顺序不动
- [x] 未知段（外部管理者写入的）永不触碰
- [x] 只作用于自身 scope 的值，不跨 user/system 合并
- [x] fixtures 新增 prepend/append 幂等与漂移用例并纳入自验脚本

- 真机验证：prepend 后重跑值不变；`a;head;head;b` 经 prepend 收敛为 `head;a;b`（重复摘除 + 位置拉回 + 其余段序不动一次覆盖）
