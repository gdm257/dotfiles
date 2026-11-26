# 02: startup-run 值收敛与 RunOnce

**What to build:** `{kind: startup-run, name: X, value: C}` item 端到端：receiver 经 PowerShell registry API 在 scope 对应的 Run 键收敛声明值（读侧 DoNotExpandEnvironmentNames 原样比较；值含 % 写 REG_EXPAND_SZ 否则 REG_SZ），`once: true` 时目标键切为 RunOnce。

**Blocked by:** 01

**Status:** done

## Comments

- [x] present 时 value 缺失响亮失败
- [x] Run 键固定 Software\\Microsoft\\Windows\\CurrentVersion\\Run；`once: true` 切 RunOnce（默认 false）
- [x] 值含 % → REG_EXPAND_SZ，否则 REG_SZ；与现值一致时跳过写入
- [x] 读侧原样读取，%VAR% 引用不被提前求值
- [x] user/system 两档 scope 均可达（system 沿用 01 的提权守卫）
- [x] fixtures 新增 startup-run --dry 断言并纳入自验脚本

- 实施备注：真机 HKCU Run 写入 REG_SZ、%SystemRoot% 值写为 ExpandString 且 raw 未展开、RunOnce 独立收敛、篡改后重跑拉回
