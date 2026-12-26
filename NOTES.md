# NOTES

## skillshare

事实不在这里：skillshare 是 SSOT，用 `skillshare status` 和目录本身查。本循环的 spec 在 `workflows/sync-skillshare.md`。

### 术语

- source：skillshare 目录里手改的文件。
- output：sync 生成到各 agent 目录的文件。
- drift：source 和 output 不一致。

### Candidate loops

- 远程 skill 跟上游：`skillshare check` / `update`。
- skillshare CLI 升级。