# 01: service 档位收敛（windows-service kind + service:apply receiver）

**What to build:** 在 manifest 中声明一个 Windows 服务为 disabled / manual / automatic / automatic-delayed 后，运行对应 domain 的 apply 能把该服务档位拉回声明值；未声明的服务不受影响。含空 manifest 落地与 receiver 的值域/身份校验（name 必填、未知 state、scope 字段出现即 fail、资源不存在 fail-fast）。

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [x] receiver 校验：缺 name fail、未知 state fail、出现 scope fail、不支持 absent/present fail
- [x] 档位收敛：disabled → Start=4；automatic-delayed → Start=2 + DelayedAutoStart=1；manual → Start=3；automatic → Start=2（清 DelayedAutoStart）
- [x] 服务不存在时响亮失败，不创建
- [x] check-receivers.sh 断言块覆盖上述校验与命令拼装，套件 exit 0
- [x] 空 manifests/windows-services.yaml 落地，apply 幂等重跑
