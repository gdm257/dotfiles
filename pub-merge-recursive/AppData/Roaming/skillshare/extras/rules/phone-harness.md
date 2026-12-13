---
outputs:
  - ~/.claude/rules/phone-harness.md
  - ~/.codex/AGENTS.md
  - ~/.dsh/AGENTS.md
  - ~/.config/opencode/AGENTS.md
  - ~/.omp/agent/AGENTS.md
  - ~/.zcode/AGENTS.md
---

- 管理 Android 模拟器（AVD 的 create / list / start / stop / remove）用 `android emulator` 替代已废弃的 `emulator` 和 `avdmanager`；操作 Android 设备或模拟器（读屏、点击、输入、截图等）用 `phone-harness`，而非 `android-cli`。
- Scoop 安装的 `android-cli` 只设 `ANDROID_USER_HOME`，`emulator.exe` 找不到 AVD，调用前设 `ANDROID_AVD_HOME=%ANDROID_USER_HOME%\avd`。
- `android emulator start` 在慢机上等不足 300 s 就报 `Unexpected end of channel` 退出，退出码不可信；以 `adb devices` 加 `getprop sys.boot_completed` 判断是否启动完成。
- Android ≤ 8.1 上 `doctor` 的 `adb did not answer` 与脚本的 `no-adb` 都是误诊：`dumpsys window` 无 `isKeyguardShowing`，锁屏探针抛错被折叠成 `no-adb`。agent workspace 的 `agent_helpers.py` 已装 `_screen_status` override（改读 `isStatusBarKeyguard`），脚本直接可用；`doctor` 不走该路径仍 FAIL，以脚本 `connection_state()` 为准。
- Windows 上调用前设 `PYTHONIOENCODING=utf-8`，否则 stdout 按 GBK 编码，中文 UI 文本乱码，`tap_text("设置")` 必败。
- 读屏用 `screen()` / `ui()`，Flutter 应用同样暴露 semantics 树；`screen_info()` 在 Windows 必崩（`import Quartz`）。
- `shell()` 遇非零退出码抛 `RuntimeError`，管道末尾是 `grep` 时追加 `|| true`。
- `tap_ui()` 只按 text / content-desc / resource-id 匹配；空的 Flutter `EditText` 从 `ui()` 取 bounds，用 `tap(x, y)`。
- 本地手机没有 install / push / pull / 录屏 helper，走 `shell()` 或宿主 `adb`；`push_file` / `open_url` 仅云机。
- PowerShell 没有 heredoc，脚本用单引号 here-string 管道：`@'...'@ | phone-harness`，结束符 `'@` 顶格。
