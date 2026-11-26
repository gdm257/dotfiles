# 03: state absent 的分粒度删除

**What to build:** `state: absent` 的 item：`mode: set` 删整个值；`mode: prepend|append` 仅从现值摘除声明段、其余段保留；变量本身不存在即成功（墓碑条目重跑无害）。删除同样分 scope、经广播生效。

**Blocked by:** 01

**Status:** done

## Comments

- [x] absent + mode set：value 不要求；变量存在则删除，不存在即成功
- [x] absent + mode prepend/append：value 必填（要摘的段），缺失响亮失败
- [x] absent + prepend/append：摘段后其余段与顺序保留；变量不存在即成功
- [x] absent + system scope：提权检查与 present 一致（模板层守卫先于 state 分支）
- [x] 删除后写入（广播）生效，跳过条件与 present 相同（现值已等于目标）
- [x] fixtures 新增 absent 用例并纳入自验脚本

- 真机验证：`%DSH_ENV_FIXTURE%\bin` 经 absent+append 摘 tail 段后原样保留；absent set 删除后键不存在，墓碑重跑 exit 0
