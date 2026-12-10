# kind schema generation fixture

从仓库根重放 `task kinds:generate` / `task kinds:check` 到一棵小型 manifest 树，断言生成的 JSON Schema 以及漂移/坏 manifest 行为。

从仓库根运行：

```sh
python fixtures/kind-schemas/check.py
```

场景：

- `manifests/01-core.yaml` / `02-gamma.yaml`：group 展开与 defaults 下传、未引用 group、数组/bool/number 类型推导、通用元数据字段。
- `manifests/03-empty.yaml`：空或仅注释 manifest 按引擎语义视为空。
- `broken/missing-kind.yaml`：缺 kind 时生成响亮失败。
- `broken-platform/invalid-platform.yaml`：非法 `platforms` 时生成响亮失败。
- 临时树：混合大小写 Kind 允许；含路径分隔符的 Kind 被拒绝。
- 真实树：generate 前后 `kinds/` 逐字节一致、Kind 集合与文件名集合相等，`task kinds:check` 干净。
