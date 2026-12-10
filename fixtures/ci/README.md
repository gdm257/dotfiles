# taskfile include check fixture

`task ci:check:taskfile` 读取根 `taskfile.yaml`，断言每个 include 都声明 `internal: true`。公开入口一律在 `taskfile.yaml` 顶层显式定义。

`task ci:test:taskfile` 驱动两个样本：

- `ok/no-includes.yaml`：没有 include 的 taskfile，检查通过并报告 0。
- `broken/public-include.yaml`：include 未声明 internal，检查失败且只点名该 include。
