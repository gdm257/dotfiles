# 04: 真机手工验收

**What to build:** 真实机器上的一次性手工验收：HKCU Run 值写入与类型、用户 Startup .lnk 创建、重跑幂等、漂移拉回、absent 删除、system scope 非管理员拒绝。

**Blocked by:** 01, 02, 03

**Status:** claimed

## Comments

- [x] user Run 值 set：写入 HKCU Run，REG_SZ；重跑幂等；漂移拉回
- [x] 值含 % 引用：REG_EXPAND_SZ 且原始值未展开保留
- [x] 用户 Startup .lnk：创建成功，target/args/workdir 正确；重跑幂等
- [x] target 不存在的 item：真机响亮失败
- [x] absent：.lnk 与 Run 值删除成功，墓碑重跑无害
- [x] system scope：非管理员 201 拒绝（管理员终端 HKLM/Common Startup 写入留手工）
- [ ] 管理员终端写 HKLM Run / Common Startup（留手工）
- [ ] 登录后启动入口实际生效（需重启/重登验证，留手工）
- [x] 手工验收结果记录回本文件 Comments

- agent 会话已覆盖 HKCU 全语义冒烟（run set/类型/RunOnce/幂等/漂移拉回/absent/墓碑、shortcut 创建/属性/幂等/absent、死链 201、目录占位 201、system 非提权 201 + 提示、空 manifest wrapper exit 0）；DSH_STARTUP_FIXTURE 已全部清理。剩余两项需管理员终端与真实重登，留手工
