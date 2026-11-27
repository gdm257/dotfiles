# 02: scheduled task 档位收敛（windows-task kind + task:apply receiver）

**What to build:** 在 manifest 中声明一个计划任务（完整路径名）为 disabled / enabled 后，apply 把任务档位拉回声明值；scope 区分 user（当前用户的每用户任务）与 system（缺省）。未声明的任务不受影响，principal / 触发器等内容原样保留。

**Blocked by:** 01（复用同一 receiver 模板与断言模式）

**Status:** ready-for-agent

- [x] receiver 校验：缺 name fail、未知 state fail、未知 scope fail、不支持 absent/present fail
- [x] scope：缺省 system；user 定位当前用户的每用户任务注册
- [x] 档位收敛：disabled / enabled 幂等
- [x] 任务路径不存在时响亮失败，不创建
- [x] check-receivers.sh 断言块，套件 exit 0
- [x] 空 manifests/windows-tasks.yaml 落地
