# 04: 真机手工验收

**What to build:** 真实注册表上的一次性手工验收：写入 HKCU/HKLM Environment 值、验证 REG_EXPAND_SZ 类型、广播后新开进程取到新值、重跑幂等、漂移拉回。

**Blocked by:** 01, 02, 03

**Status:** claimed

## Comments

- [ ] user scope set：新值写入，新开 PowerShell 进程可见
- [x] system scope set：管理员终端运行成功；非管理员运行得到清晰报错（非提权 201 + 提示已验证；管理员终端写入待手工）
- [ ] Path 段 prepend：新开进程 PATH 头部含声明段；重跑不重复
- [x] 值含 `%` 引用：写为 REG_EXPAND_SZ 且展开正确（HKCU 真机：类型 ExpandString、原始值未展开保留）
- [x] absent 删除：变量从注册表消失，新开进程不再可见（注册表侧已验证；新进程可见性待手工，广播依赖 Explorer 转发）
- [ ] 手工验收结果记录回本文件 Comments

- agent 会话已覆盖 HKCU 全语义冒烟（set/prepend/append/absent/类型/幂等/漂移）；剩余两项需管理员终端或 Explorer 广播链路，留手工：管理员写 HKLM、新进程取新值
