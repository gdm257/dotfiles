# Kind JSON Schemas

`kinds/<kind>.json` 是 Manifest Item 的 JSON Schema，每个当前使用的 Kind 一份，由 `manifests/` 生成。禁止手改。

```sh
task kinds:generate   # 从 manifests 写入 kinds/*.json
task kinds:check      # kinds/*.json 与 manifests 漂移时失败
```

每份 schema 固定包含这些通用字段：

| 字段 | 形状 |
|---|---|
| `kind` | `const`，唯一结构必填 |
| `name` | string |
| `labels` | `key=value` 字符串数组 |
| `annotations` | 自由字符串数组 |
| `platforms` | 引擎保留键，string 或 string 数组 |

Kind 专属字段与类型来自当前使用该 Kind 的 Item。嵌套对象不展开，`additionalProperties: true` 保持开放声明字段模型：字段必填性与值域仍由 Receiver 决定。
