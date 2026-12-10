Status: ready-for-agent

# Kind JSON Schema：从 Manifest 派生每个 Kind 的机器可读契约

## Problem Statement

Manifest 的结构契约只规定 Item 必含一个 `kind`，其余字段开放，由 Receiver 按 Kind 解释，且 Receiver 必须静默容忍未知字段。除 `kind` 外，当前没有任何机器可读的 Kind 级契约：

- 编辑器无法为某个 Kind 的 Item 补全字段或提示类型错误，作者只能读 Receiver 的命令模板反推字段。
- 外部消费者（资源盘点、表单/文档生成、校验工具）要么硬编码字段表，要么重新解析 manifests 并猜测类型。
- `labels` 目前只在 `scoop-app` 上零散出现（`key=value` 列表），`annotations` 完全未使用；二者都没有被定义为通用字段，也没有统一形状。
- 字段类型写错（例如 `version` 写成裸浮点、`state` 写成 bool）在 dispatch 阶段不会被发现，只能等到 Receiver 执行时才可能暴露。

## Solution

在 `kinds/` 下为每个当前使用的 Kind 生成一份自包含 JSON Schema，路径严格为 `kinds/<kind-name>.json`。每份 schema 固定声明用户要求的四个通用字段 `kind`（`const`、必填）、`name`、`labels`、`annotations`，并把引擎保留键 `platforms` 作为通用属性一并声明；其余字段从 `manifests/` 中该 Kind 的 Item 实际用法推导。

Schema 由 `task kinds:generate` 从 manifests 生成，由 `task kinds:check` 检测漂移与覆盖缺口。引擎、Receiver 与 manifest 格式均不变；这些 schema 是对当前用法的派生描述，不是新的语义权威。

## User Stories

1. As a Manifest 作者, I want 编辑器按 Item 的 Kind 补全可用字段, so that 不必读 Receiver 模板就能写对字段。
2. As a Manifest 作者, I want 已知字段的类型错误被标出, so that `version: 3.11` 这类裸浮点或 `state: true` 这类乱写能在 apply 前发现。
3. As a Manifest reviewer, I want 每个 Kind 的字段清单可机器读取, so that review 时不用逐个 grep Receiver。
4. As a Manifest 作者, I want `labels` 在任意 Kind 上都被识别为通用字段, so that 我可以统一标注资源来源（如 `dotfiles.gdm.us.ci/data-source=...`）。
5. As a Manifest 作者, I want `annotations` 在任意 Kind 上都被识别为通用字段, so that 我可以在不改 schema 的前提下附加自由元数据。
6. As a 工具作者, I want 一个 Kind 对应一个 `kinds/<kind>.json`, so that 我可以用 Kind 名直接定位 schema，不需要中心索引。
7. As a 工具作者, I want 每份 schema 自包含, so that 我读取单个文件即可校验，不必解析 `$ref` 链。
8. As a 工具作者, I want 通用字段在每份 schema 中形状一致, so that 通用元数据处理代码只写一次。
9. As a 维护者, I want schema 从 manifests 生成而不是手写, so that Kind 字段变化只改一处 source of truth。
10. As a 维护者, I want `task kinds:check` 在 schema 漂移或漏 Kind 时失败, so that 我能在提交前发现忘记重新生成。
11. As a 维护者, I want Kind 消失后对应 schema 在生成时被删除, so that `kinds/` 只反映当前使用的 Kind。
12. As a 维护者, I want 生成结果确定（排序、缩进、换行固定）, so that 重新生成产生零噪音 diff。
13. As a 维护者, I want 生成遵循引擎的 Group 展开与默认值下传, so that schema 字段与引擎实际透传的 Item 一致。
14. As a 跨平台用户, I want schema 覆盖所有平台而不仅是当前 OS, so that 契约不会随运行平台变化。
15. As a 维护者, I want YAML 解析复用引擎的解析器, so that 宽松 YAML（如 `@` 开头标量）不会导致某项被静默漏掉。
16. As a 维护者, I want parse/structure 错误响亮失败并带 manifest 路径, so that 生成不会产出部分或错误的 schema。
17. As a 维护者, I want 只有 `kind` 是结构必填, so that schema 不会虚构 Receiver 并不强制的 required。
18. As a 维护者, I want 未知字段仍被允许, so that ADR-0002 的开放字段模型不被 schema 收紧。
19. As a 新贡献者, I want 一个明确的重新生成/检查命令, so that 我不需要理解提取逻辑。
20. As a 消费者, I want 文件名与 Kind 值完全一致, so that Kind 到文件的映射无歧义。

## Implementation Decisions

### Deliverable and file shape

- 在仓库根的 `kinds/` 下生成 `<kind-name>.json`，一个 Kind 一份，文件名与 Kind 标量完全一致（Kind 约定小写 kebab-case）。
- 每份文件自包含：JSON Schema draft 2020-12（`$schema` 指向 `https://json-schema.org/draft/2020-12/schema`），不设 `$id`，不用 `$ref` 拆分公共片段，`title` 为 Kind 名。
- 顶层为 `type: object`，`additionalProperties: true`，`required` 仅含 `kind`。

### Common fields

- 每份 schema 的 `properties` 固定包含：
  - `kind`：`{ "const": "<kind-name>" }`，结构必填。
  - `name`：`string`，可选。
  - `labels`：字符串数组，元素为 `key=value`，schema 以 `pattern: "^[^=]+="` 约束；沿用现有 `scoop-app` 的数据形状，改成 map 属另行迁移。
  - `annotations`：自由字符串数组，可选。
  - `platforms`：引擎保留键，通用类型为 `type: ["string", "array"]`、数组元素 `string`；引擎允许任意 Item 声明，故不按 Kind 收紧。
- `group` 只存在于 `items` 的引用条目，展开后的 Item 不携带它，因此不进入 schema。
- 四个通用元数据字段之外的字段一律可选；Receiver 仍是字段必填性与值域的唯一权威。

### Kind field derivation

- 数据源为 `manifests/*.yaml`。按引擎语义展开：处理 `items` 的内联 Item 与 `{group: <name>}` 引用，引用条目上除 `kind`/`platforms`/`group` 外的字段作为 defaults 下传给组内未声明该键的成员。
- 不应用 `platforms` 过滤：schema 覆盖 Item 在任意平台上的形态；但仍按引擎值域校验 `platforms`（`windows` / `linux` / `darwin`，可带 `/arch`）。
- 未被任何 `items` 引用的 Group 不参与推导，因为引擎不会迭代它们；被引用的 Group 全部参与。
- 每个 Kind 的字段集合为其展开后所有 Item 上出现过的非保留字段之并集。
- 字段类型从观测值推导，规则固定：
  - bool 先判为 `boolean`，再判 integer/number。
  - 整数为 `integer`，非整数数值为 `number`，字符串为 `string`，映射为 `object`，列表为 `array`，空值为 `null`。
  - `array` 的 `items` 由元素类型并集推导；空数组给 `items: {}`。
  - `object` 只声明 `type: object, additionalProperties: true`，不递归展开嵌套键。
  - 同一字段观测到多种类型时 `type` 取并集；无法归类的值省略 `type`。
- 不生成 `enum`：值域（如 `state`、`scope`、`mode`）由各 Receiver 就地校验，schema 不复制一份会过期的枚举。
- 不生成除 `kind` 以外的 `required`：字段是否必填由 Receiver 决定，schema 不从"当前恰好都写了"推断必填。

### Generate, check, and sync

- 新增两个顶层任务入口：`task kinds:generate` 写入 `kinds/`，`task kinds:check` 校验同步性并以退出码表达结果。实现任务放在 `internal: true` 的 include 中，顶层 `taskfile.yaml` 在 manifest 任务之前显式定义 `kinds:generate` / `kinds:check` wrapper，与 `manifests:*` 对 `manifest:dispatch` 的模式一致。
- `check` 重新推导并与磁盘比对；发现漂移、缺失 Kind、或 `kinds/` 中存在当前 manifest 不使用的 `*.json` 时报错退出非 0，错误信息列出涉及的 Kind 与文件。
- `generate` 是收敛操作：删除当前 Kind 集合之外的 `kinds/*.json`，保留 `kinds/README.md` 等非 `*.json` 文件。
- 输出确定：顶层键与 `properties` 按键排序，2 空格缩进，文件尾换行，UTF-8；内容未变化的文件不重写。
- 实现用一个仓库内脚本承载推导逻辑，只依赖标准库与仓库既有工具；YAML 解析复用引擎同款解析器（通过一个独立的、不加入 task list 的 YAML→JSON helper taskfile），不引入新的 YAML 依赖，并让 `@` 开头标量等宽松语法与引擎行为一致。
- 脚本接受可选的 manifest 根目录与输出目录覆盖（默认仓库内 `manifests/` 与 `kinds/`），供 fixture 在不触碰真实树的情况下跑 generate/check。
- 空 manifest（`fromYaml` 返回 nil）按引擎语义视为空；非法 `platforms`、未知 group、嵌套 group、非 map Item、缺 kind 等结构错误仍响亮失败，错误信息带 manifest 路径与展开序号，生成整体失败，不写半套结果。
- 在 `kinds/README.md` 写明：schema 由 manifests 派生、不要手改、重新生成与检查命令、以及 `additionalProperties: true` 的开放字段约定。

### Contract boundaries

- 不修改引擎或 Receiver；manifest 语义不变。唯一例外是 `manifests/dsh.yaml` 的 `@` 开头标量补引号（10 处）：原先 `fromYaml` 解析失败后被引擎的 `default dict` 静默吞掉，整个 manifest 从未被 dispatch；补引号后该 manifest 首次真正生效。
- 这些 schema 是派生文档，不是 Kind 注册表；ADR-0002 的"kind 无中心注册表、语义由 Receiver 决定"继续成立。
- 不把 schema 接入 dispatch 做运行期校验；引擎保持零语义。
- Kind 值域仍由 Receiver 决定；生成器只为文件名安全拒绝路径分隔符与 Windows 非法字符，不额外要求小写 kebab-case。

### Shape contract (example, not final files)

以当前 `env-var` 为例，schema 内容如下（实际文件按键排序；此处只展示形状）：

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "env-var",
  "type": "object",
  "required": ["kind"],
  "properties": {
    "kind": { "const": "env-var" },
    "name": { "type": "string" },
    "labels": { "type": "array", "items": { "type": "string", "pattern": "^[^=]+=" } },
    "annotations": { "type": "array", "items": { "type": "string" } },
    "platforms": { "type": ["string", "array"], "items": { "type": "string" } },
    "value": { "type": "string" }
  },
  "additionalProperties": true
}
```

## Testing Decisions

- 好的测试只测外部契约：给定 manifest 树，`kinds:generate` 产出的文件内容，以及 `kinds:check` 的退出码与错误信息；不测脚本内部的函数或数据结构。
- 唯一 seam 是两个任务入口加上 `kinds/` 目录本身。fixture 通过可选的 manifest 根目录/输出目录覆盖来驱动同一入口，不在脚本内部另开测试 seam。
- 新增 fixture manifest 树，覆盖：
  - 内联 Item 与 Group 引用，且验证引用条目 defaults 下传后的字段；
  - 同一 Kind 的多种字段类型；
  - `labels` / `annotations` / `platforms` 的通用形状；
  - 未被引用的 Group 不产生 Kind；
  - 同一 Kind 在多个平台上的 Item 都参与推导；
  - Kind 消失后对应 schema 被删除；
  - manifest 结构错误时响亮失败；
  - 空或仅注释 manifest 按引擎语义视为空；
  - 非法 `platforms` 响亮失败。
- 断言方式沿用仓库既有 fixture 风格：shell/标准库断言生成文件的关键事实（文件名集合、`kind` const、通用字段、字段类型、`additionalProperties`），而不是维护整份 golden JSON。
- 对真实树跑一条端到端检查：`task kinds:generate` 前后 `kinds/` 内容逐字节一致（等价于 `git diff --exit-code kinds/`），且 manifests 中的 Kind 集合与 `kinds/*.json` 文件名集合相等；`task kinds:check` 返回 0。
- Prior art：`fixtures/manifest-dispatch/` + `check-dispatch.sh`、`fixtures/manifest-runtimes/check.py`。均为从仓库根手工重放的断言脚本，不接 CI。
- 编辑器消费是一次性手工冒烟：把某个单 Kind 的 manifest 指向对应 schema，确认补全与类型诊断生效；不落自动化测试。

## Out of Scope

- 严格 schema（`additionalProperties: false`）、`enum`、按 Kind 的 `required`：这些需要把 Receiver 的接受字段与值域也纳入数据源，超出"从 manifests 获取当前定义"。
- 在引擎、dispatch 或 CI 中用 schema 校验 manifests；仓库当前没有 CI，且引擎必须保持零语义。
- 修改 manifest 格式、Receiver，或把 `labels` 迁移成 map / 批量补 `annotations`。
- 为当前 manifests 里不存在的 Kind 预生成 schema；新增 Kind 后重新生成即可。
- schema 的 `$id`、版本化、发布 URL，以及 `kinds/index.json` 之类的中心索引。
- 把 `kinds:check` 接入任何钩子或流水线。

## Further Notes

- 术语遵循 `GLOSSARY.md`：Manifest、Item、Kind、Group、Receiver。schema 不是新领域概念，只是 Kind 当前用法的派生视图。
- 规格撰写时的快照：manifests 中共 51 个 Kind；`scoop-app` 的 Item 最多；`labels` 仅 `scoop-app` 使用（147 个 Item），`annotations` 尚无使用。数量会随 manifests 变化，不作为契约。
- `manifests/dsh.yaml` 原有 10 处 `@` 开头的未加引号标量（如 `name: @xmanrui/dsh-im`）。go-task 的 `fromYaml` 对它返回 nil，而 dispatch 用 `default dict` 兜底，导致整个 manifest 一直被静默跳过；本次为该文件补上引号，引擎与生成器都能读到全部 Item。严格 YAML 编辑器现在也能直接打开该文件。
- 类型推导是生成时快照：某个 Kind 新增字段后，schema 只有在重新生成后才包含它；`kinds:check` 会把这种漂移暴露出来。
- 当前 `labels` 是字符串列表而非 map。保持列表形状是为了不改动 147 个既有 Item；若未来要 K8s 式 map 语义，应作为独立迁移并同步改 schema。
