#!/usr/bin/env bash
# 从仓库根运行，仅实跑 echo / shell，不执行安装命令。
set -eu

output=''
code=0
# manifest include 在根 taskfile 中 internal:true，CLI 不可直呼；改经 taskfile.d/manifest.yaml 调用
task() {
  _args=()
  for _a in "$@"; do
    case $_a in
      manifest:*) _args+=(--taskfile taskfile.d/manifest.yaml --dir . "${_a#manifest:}") ;;
      *) _args+=("$_a") ;;
    esac
  done
  command task "${_args[@]}"
}
capture() {
  code=0
  if [ "${1:-}" = --dry ]; then
    output=$(task "$@" 2>&1) || code=$?
  else
    output=$(task --silent "$@" 2>&1) || code=$?
  fi
}
check() {
  if ! "$@"; then
    printf 'FAIL: %s\n%s\n' "$*" "$output" >&2
    exit 1
  fi
}

capture manifest:dispatch MANIFEST=fixtures/manifest-dispatch/group-coe-propagation.yaml CALLS=echo=echo:replay CONTINUE_ON_ERROR=true
check test "$code" = 201
check test "${output#*item=prop-2 }" != "$output"
check test "${output#*item=never-reached }" = "$output"
check test "${output#*item=after-group }" = "$output"
printf 'PASS: explicit false stops group with global true\n'

capture manifest:dispatch MANIFEST=fixtures/manifest-dispatch/fail-fast.yaml CALLS=echo=echo:replay CONTINUE_ON_ERROR=true
check test "$code" = 201
check test "${output#*item=never }" != "$output"
check test "${output#*failed: boom}" != "$output"
printf 'PASS: absent item flag inherits global true\n'

fixture=fixtures/manifest-dispatch/receivers.taskfile.yaml
capture --dry manifest:scoop:uninstall 'ITEM_JSON={"kind":"scoop-app","name":"gdm257/starpie","state":"absent"}'
check test "$code" = 0
check test "${output#*scoop list starpie }" != "$output"
check test "${output#*scoop list gdm257/starpie}" = "$output"
printf 'PASS: scoop:uninstall probes installed list by bare name\n'

capture --dry manifest:scoop:install 'ITEM_JSON={"kind":"scoop-app","name":"gdm257/starpie","global":true}'
check test "$code" = 0
check test "${output#*scoop install --global gdm257/starpie}" != "$output"
printf 'PASS: scoop:install renders global scope\n'

capture --dry manifest:scoop:install 'ITEM_JSON={"kind":"scoop-app","name":"starpie","global":true,"elevated":true}'
check test "$code" = 0
check test "${output#*sudo scoop install --global starpie}" != "$output"
printf 'PASS: scoop:install global composes with elevated\n'

capture --dry manifest:scoop:uninstall 'ITEM_JSON={"kind":"scoop-app","name":"gdm257/starpie","state":"absent","global":true}'
check test "$code" = 0
check test "${output#*scoop list --global starpie }" != "$output"
check test "${output#*scoop uninstall --global gdm257/starpie}" != "$output"
check test "${output#*scoop list starpie }" = "$output"
printf 'PASS: scoop:uninstall probes and uninstalls global scope\n'

capture --taskfile "$fixture" shell 'ITEM_JSON={"kind":"shell","cmd":"echo standalone-shell"}'
check test "$code" = 0
check test "$output" = standalone-shell
capture --taskfile "$fixture" shell 'ITEM_JSON={"kind":"shell","cmd":"false","continue_on_error":false}' CONTINUE_ON_ERROR=true
check test "$code" = 201
capture --taskfile "$fixture" shell 'ITEM_JSON={"kind":"shell","cmd":"false","continue_on_error":true}' CONTINUE_ON_ERROR=false
check test "$code" = 0
capture --taskfile "$fixture" shell:fail-log "FAIL_LOG=${TMPDIR:-${TEMP:-/tmp}}/receiver contract faillog"
check test "$code" = 0
check test "$output" = 'failed: false'
printf 'PASS: standalone shell and incoming FAIL_LOG with spaces\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","grants":["user1:(OI)(CI)F","S-1-5-32-545:(OI)(CI)RX"]}'
check test "$code" = 0
check test "${output#*'icacls "fixture dir" /grant:r "user1:(OI)(CI)F" /grant:r "S-1-5-32-545:(OI)(CI)RX"'}" != "$output"
check test "${output#*icacls}" != "$output"
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'if ! [ -e "fixture dir" ]'}" != "$output"
check test "${output#*'acl:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'acl:apply: path not found: fixture dir'}" != "$output"
printf 'PASS: acl:apply assembles single icacls with admin and path guards\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir"}'
check test "$code" = 0
check test "${output#*icacls}" = "$output"
printf 'PASS: acl:apply without grants runs no icacls\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","grants":["user1:(OI)(CI)F","no-colon"]}'
check test "$code" != 0
check test "${output#*"acl:apply: grant 'no-colon' missing ':'"}" != "$output"
printf 'PASS: acl:apply rejects grant without colon\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","owner":"some-user"}'
check test "$code" = 0
check test "${output#*takeown /f \"fixture dir\" /u \"some-user\"}" != "$output"
check test "${output#*icacls}" = "$output"
check test "${output#*takeown /r}" = "$output"
printf 'PASS: acl:apply owner-only runs takeown without recursion or icacls\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","owner":"S-1-5-32-544","grants":["user1:F"],"recursive":true}'
check test "$code" = 0
check test "${output#*powershell -NoProfile -Command}" != "$output"
check test "${output#*GetAccessControl().AreAccessRulesProtected}" != "$output"
check test "${output#*'{ rc=0; while read -r p; do { takeown /f "$p" /u "S-1-5-32-544" && icacls "$p" /grant:r "user1:F"; } || rc=1; done; exit "$rc"; }'}" != "$output"
check test "${output#*'} || rc=1;'}" != "$output"
check test "${output#*'exit "$rc"'}" != "$output"
check test "${output#*/t /c}" = "$output"
printf 'PASS: acl:apply recursive converges per path and propagates loop failures\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","owner":"some-user","grants":["user1:F"]}'
check test "$code" = 0
check test "${output#*takeown /f \"fixture dir\" /u \"some-user\" && icacls \"fixture dir\" /grant:r \"user1:F\"}" != "$output"
check test "${output#*/r}" = "$output"
check test "${output#*powershell}" = "$output"
check test "${output#*/reset}" = "$output"
printf 'PASS: acl:apply owner and grants default to top level only without inheritance\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","owner":"some-user","grants":["user1:F"],"inheritance":"reset"}'
check test "$code" = 0
check test "${output#*icacls \"fixture dir\" /reset && takeown /f \"fixture dir\" /u \"some-user\" && icacls \"fixture dir\" /grant:r \"user1:F\"}" != "$output"
printf 'PASS: acl:apply inheritance reset precedes owner and grants convergence\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","inheritance":"reset"}'
check test "$code" = 0
check test "${output#*icacls \"fixture dir\" /reset}" != "$output"
check test "${output#*takeown}" = "$output"
check test "${output#*/grant}" = "$output"
printf 'PASS: acl:apply reset only runs icacls reset and nothing else\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","inheritance":"disable","grants":["user1:F"]}'
check test "$code" = 0
check test "${output#*icacls \"fixture dir\" /inheritance:d && icacls \"fixture dir\" /grant:r \"user1:F\"}" != "$output"
check test "${output#*/reset}" = "$output"
printf 'PASS: acl:apply inheritance disable precedes grants convergence\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture dir","inheritance":"enforce"}'
check test "$code" != 0
check test "${output#*"acl:apply: unknown inheritance enforce"}" != "$output"
printf 'PASS: acl:apply rejects unknown inheritance value\n'

capture --dry manifest:acl:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'acl: unknown kind scoop-app'}" != "$output"
printf 'PASS: acl:apply self-validates kind\n'

faillog="${TMPDIR:-${TEMP:-/tmp}}/acl-path-receiver-faillog"
rm -f "$faillog"
capture manifest:acl:apply 'ITEM_JSON={"kind":"acl-path","path":"fixture-dir-missing","continue_on_error":true}' "FAIL_LOG=$faillog"
check test "$code" = 0
check read -r logged < "$faillog"
check test "${logged#failed: }" != "$logged"
printf 'PASS: acl:apply missing path with continue_on_error logs FAIL_LOG and continues\n'

capture --dry manifest:acl:lock 'ITEM_JSON={"kind":"acl-lock","path":"fixture dir"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'acl:lock: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'acl:lock: path not found: fixture dir'}" != "$output"
check test "${output#*powershell -NoProfile -Command}" != "$output"
check test "${output#*'$p="fixture dir"'}" != "$output"
check test "${output#*'$acl.SetAccessRuleProtection($true, $false)'}" != "$output"
check test "${output#*'$acl.RemoveAccessRule($_)'}" != "$output"
check test "${output#*'@("S-1-5-18","S-1-5-32-544")'}" != "$output"
check test "${output#*ReadAndExecute}" != "$output"
check test "${output#*ContainerInherit,ObjectInherit}" != "$output"
check test "${output#*'$acl.SetOwner'}" != "$output"
check test "${output#*'Set-Acl -LiteralPath $p -AclObject $acl'}" != "$output"
check test "${output#*'[ -d "fixture dir" ]'}" != "$output"
check test "${output#*'$converged=$false'}" != "$output"
check test "${output#*'AreAccessRulesProtected'}" != "$output"
check test "${output#*'$good.Count -eq 2'}" != "$output"
check test "${output#*'CreateDirectory'}" = "$output"
printf 'PASS: acl:lock assembles fixed lockdown recipe with guards and converge skip\n'

capture --dry manifest:acl:lock 'ITEM_JSON={"kind":"acl-lock","path":"fixture dir","create":true}'
check test "$code" = 0
check test "${output#*'[System.IO.Directory]::CreateDirectory($p)'}" != "$output"
check test "${output#*'acl:lock: path not found'}" = "$output"
check test "${output#*'[ -d "fixture dir" ]'}" = "$output"
printf 'PASS: acl:lock declared create skips not-found guard and pre-creates via powershell\n'

capture --dry manifest:acl:lock 'ITEM_JSON={"kind":"acl-path","path":"fixture dir"}'
check test "$code" != 0
check test "${output#*'acl:lock: unknown kind acl-path'}" != "$output"
printf 'PASS: acl:lock self-validates kind\n'

faillog="${TMPDIR:-${TEMP:-/tmp}}/acl-lock-receiver-faillog"
rm -f "$faillog"
capture manifest:acl:lock 'ITEM_JSON={"kind":"acl-lock","path":"fixture-dir-missing","continue_on_error":true}' "FAIL_LOG=$faillog"
check test "$code" = 0
check read -r logged < "$faillog"
check test "${logged#failed: }" != "$logged"
check test "${logged#*'failed: acl:lock '}" != "$logged"
printf 'PASS: acl:lock missing path with continue_on_error logs FAIL_LOG and continues\n'

capture --dry manifest:link:apply 'ITEM_JSON={"kind":"sym-link","src":"apps/*","dst":"~/AppData/Roaming/"}'
check test "$code" = 0
check test "${output#*pwsh -NoProfile -Command}" != "$output"
check test "${output#*\$src=\"apps/*\"}" != "$output"
check test "${output#*'Get-ChildItem -Path $src -Force'}" != "$output"
check test "${output#*'ErrorActionPreference="Stop"'}" != "$output"
check test "${output#*'New-Item -ItemType SymbolicLink -Path $t -Value $m.FullName'}" != "$output"
check test "${output#*'Join-Path $dst $m.Name'}" != "$output"
check test "${output#*'$dst.EndsWith("/")'}" != "$output"
check test "${output#*'-replace "^~", $env:USERPROFILE'}" != "$output"
check test "${output#*'link:apply: exists and is not a symbolic link: $t'}" != "$output"
check test "${output#*'Remove-Item -LiteralPath $t -Force'}" != "$output"
check test "${output#*'New-Item -ItemType Directory -Path $pp -Force'}" != "$output"
check test "${output#*'link:apply: dst must be ~/-anchored'}" != "$output"
check test "${output#*'[IO.Path]::GetFullPath($cur) -ieq [IO.Path]::GetFullPath($m.FullName)'}" != "$output"
printf 'PASS: link:apply assembles dotglob symlink convergence\n'

capture --dry manifest:link:apply 'ITEM_JSON={"kind":"sym-link","src":"dotfiles/*"}'
check test "$code" = 0
check test "${output#*\$src=\"dotfiles/*\"}" != "$output"
check test "${output#*\$dst=\"~/\"}" != "$output"
printf 'PASS: link:apply defaults dst to home directory\n'

capture --dry manifest:link:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'link: unknown kind scoop-app'}" != "$output"
printf 'PASS: link:apply self-validates kind\n'

capture --dry manifest:link:apply 'ITEM_JSON={"kind":"sym-link","src":"x","state":"absent"}'
check test "$code" != 0
check test "${output#*'link:apply: unexpected state absent'}" != "$output"
printf 'PASS: link:apply rejects absent state\n'

capture manifest:link:apply 'ITEM_JSON={"kind":"sym-link","src":"fixtures/*.no-such-glob","dst":"~/no-such-dir/"}'
check test "$code" = 0
check test -z "$output"
printf 'PASS: link:apply zero-match glob succeeds silently\n'

capture manifest:link:apply 'ITEM_JSON={"kind":"sym-link","src":"fixtures/no-such-file","dst":"~/no-such-file"}'
check test "$code" != 0
check test "${output#*Get-ChildItem}" != "$output"
printf 'PASS: link:apply fails loudly on missing exact-path src\n'

capture --dry manifest:logon-task:register 'ITEM_JSON={"kind":"logon-task","name":"fixture task","cmd":"C:/home/system/oobe/per-user.cmd","args":"--quiet"}'
check test "$code" = 0
check test "${output#*powershell -NoProfile -Command}" != "$output"
check test "${output#*'Get-CimClass -Namespace Root/Microsoft/Windows/TaskScheduler -ClassName MSFT_TaskLogonTrigger'}" != "$output"
check test "${output#*'New-ScheduledTaskPrincipal -GroupId "S-1-5-32-545" -LogonType Interactive'}" != "$output"
check test "${output#*'-Execute "C:/home/system/oobe/per-user.cmd" -Argument "--quiet"'}" != "$output"
check test "${output#*'Register-ScheduledTask -TaskName "fixture task"'}" != "$output"
printf 'PASS: logon-task:register assembles any-user logon task with interactive group principal\n'

capture --dry manifest:logon-task:register 'ITEM_JSON={"kind":"logon-task","name":"fixture","cmd":"C:/per-user.cmd"}'
check test "$code" = 0
check test "${output#*-Argument}" = "$output"
printf 'PASS: logon-task:register omits argument without declared args\n'

capture --dry manifest:logon-task:register 'ITEM_JSON={"kind":"logon-task","name":"fixture"}'
check test "$code" != 0
check test "${output#*'logon-task: missing cmd'}" != "$output"
printf 'PASS: logon-task:register rejects item without cmd\n'

capture --dry manifest:logon-task:register 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'logon-task: unknown kind scoop-app'}" != "$output"
printf 'PASS: logon-task:register self-validates kind\n'

capture --dry manifest:registry:set 'ITEM_JSON={"kind":"registry-value","path":"HKLM\\SOFTWARE\\fixture","name":"FixtureValue","type":"REG_DWORD","value":"1"}'
check test "$code" = 0
check test "${output#*'/t REG_DWORD /d "1" /f'}" != "$output"
printf 'PASS: registry:set assembles reg add with declared type and value\n'

capture --dry manifest:registry:set 'ITEM_JSON={"kind":"registry-value","path":"HKLM\\SOFTWARE\\fixture","name":"FixtureValue"}'
check test "$code" = 0
check test "${output#*'/t REG_SZ '}" != "$output"
printf 'PASS: registry:set defaults type to REG_SZ\n'

capture --dry manifest:registry:set 'ITEM_JSON={"kind":"registry-value","path":"HKCU\\Software\\fixture","name":"v","value":"1"}'
check test "$code" != 0
check test "${output#*'registry:set: non-HKLM path rejected: HKCU'}" != "$output"
printf 'PASS: registry:set rejects non-HKLM path\n'

capture --dry manifest:registry:set 'ITEM_JSON={"kind":"registry-value","path":"HKLM\\SOFTWARE\\fixture","name":"v","type":"REG_BOGUS","value":"1"}'
check test "$code" != 0
check test "${output#*'registry:set: unknown type REG_BOGUS'}" != "$output"
printf 'PASS: registry:set rejects unknown type\n'

capture --dry manifest:registry:set 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'registry: unknown kind scoop-app'}" != "$output"
printf 'PASS: registry:set self-validates kind\n'

# registry:set 收敛语义经 PATH stub reg（fixtures/manifest-runtimes/stubs）实跑，REG_STUB_STATE 文件即注册表
regstate="${TMPDIR:-${TEMP:-/tmp}}/registry-receiver-state"
export REG_STUB_STATE="$regstate"
regitem='ITEM_JSON={"kind":"registry-value","path":"HKLM\\SOFTWARE\\home-fixture","name":"FixtureValue","type":"REG_DWORD","value":"1"}'
: > "$regstate"
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:registry:set "$regitem"
check test "$code" = 0
check test "$(cat "$regstate")" = 'HKLM\SOFTWARE\home-fixture|FixtureValue=1'
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:registry:set "$regitem"
check test "$code" = 0
check test "$(cat "$regstate")" = 'HKLM\SOFTWARE\home-fixture|FixtureValue=1'
printf 'PASS: registry:set writes value and rerun converges unchanged\n'

printf 'HKLM\\SOFTWARE\\home-fixture|FixtureValue=99\n' > "$regstate"
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:registry:set "$regitem"
check test "$code" = 0
check test "$(cat "$regstate")" = 'HKLM\SOFTWARE\home-fixture|FixtureValue=1'
printf 'PASS: registry:set pulls drifted value back to declared\n'

# browser:extension 五路 fan-out、update_url 缺省、坏 id / 异 kind 校验，收敛语义经 PATH stub reg 实跑
capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh"}'
check test "$code" = 0
for _p in 'HKLM\SOFTWARE\Policies\Google\Chrome' 'HKLM\SOFTWARE\Policies\Microsoft\Edge' 'HKLM\SOFTWARE\Policies\BraveSoftware\Brave' 'HKLM\SOFTWARE\Policies\Chromium' 'HKLM\SOFTWARE\Policies\CatsxpSoftware\Catsxp'; do
  _exp="reg add \"${_p}\\ExtensionInstallForcelist\" /v \"ddkjiahejlhfcafbddmgiahcphecmpfh\" /t REG_SZ /d \"ddkjiahejlhfcafbddmgiahcphecmpfh;https://clients2.google.com/service/update2/crx\" /f"
  check test "${output#*"$_exp"}" != "$output"
done
printf 'PASS: browser:extension fans out default-url forcelist to five browsers\n'

capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh","update_url":"https://example.com/update.xml"}'
check test "$code" = 0
check test "${output#*'https://example.com/update.xml'}" != "$output"
printf 'PASS: browser:extension honors declared update_url\n'

for badid in 'ddkjiahejlhfcafbddmgiahcphecmpf' "$(printf %s ddkjiahejlhfcafbddmgiahcphecmpfh | tr a-p A-P)" 'qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq'; do
  capture --dry manifest:browser:extension "ITEM_JSON={\"kind\":\"browser-extension\",\"id\":\"$badid\"}"
  check test "$code" != 0
  check test "${output#*"browser:extension: invalid id $badid"}" != "$output"
done
printf 'PASS: browser:extension rejects short, uppercase, out-of-alphabet ids\n'

capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"registry-value","path":"HKLM\\SOFTWARE\\fixture","name":"v","value":"1"}'
check test "$code" != 0
check test "${output#*'browser:extension: unknown kind registry-value'}" != "$output"
printf 'PASS: browser:extension self-validates kind\n'

capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh","state":"skipped"}'
check test "$code" = 0
check test "${output#*reg add}" = "$output"
capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"not-an-id","state":"skipped"}'
check test "$code" = 0
check test "${output#*reg add}" = "$output"
printf 'PASS: browser:extension skips items before writing or validating ids\n'

capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh","state":"absent"}'
check test "$code" != 0
check test "${output#*'browser:extension: unsupported state absent'}" != "$output"
printf 'PASS: browser:extension rejects absent and unknown states\n'

regstate="${TMPDIR:-${TEMP:-/tmp}}/browser-receiver-state"
export REG_STUB_STATE="$regstate"
extitem='ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh"}'
: > "$regstate"
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:browser:extension "$extitem"
check test "$code" = 0
check test "$(sort "$regstate" | uniq | wc -l)" = 5
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:browser:extension "$extitem"
check test "$code" = 0
check test "$(sort "$regstate" | uniq | wc -l)" = 5
printf 'PASS: browser:extension converges five forcelist entries, rerun idempotent\n'

printf 'HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\ExtensionInstallForcelist|manual=drift\n' >> "$regstate"
PATH="$(pwd)/fixtures/manifest-runtimes/stubs:$PATH" capture manifest:browser:extension "$extitem"
check test "$code" = 0
check test "$(sort "$regstate" | uniq | wc -l)" = 6
check grep -q 'manual=drift' "$regstate"
printf 'PASS: browser:extension leaves out-of-manifest drift untouched\n'

capture --dry manifest:browser:extension 'ITEM_JSON={"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh","elevated":true}'
check test "$code" = 0
check test "${output#*'sudo reg add "HKLM\SOFTWARE\Policies\Google\Chrome'}" != "$output"
printf 'PASS: browser:extension elevates reg add when item declares elevated\n'

capture --dry manifests:browser-extensions:set
check test "$code" = 0
_browser_items=$(grep -c '^  - kind: browser-extension' manifests/browser-extensions.yaml || true)
_browser_skipped=$(grep -c '^    state: skipped' manifests/browser-extensions.yaml || true)
check test "$(printf '%s' "$output" | grep -o 'reg add' | wc -l)" = "$(( (_browser_items - _browser_skipped) * 5 ))"
for _p in 'HKLM\SOFTWARE\Policies\Google\Chrome' 'HKLM\SOFTWARE\Policies\Microsoft\Edge' 'HKLM\SOFTWARE\Policies\BraveSoftware\Brave' 'HKLM\SOFTWARE\Policies\Chromium' 'HKLM\SOFTWARE\Policies\CatsxpSoftware\Catsxp'; do
  check test "${output#*"$_p\\ExtensionInstallForcelist"}" != "$output"
done
printf 'PASS: manifests:browser-extensions:set routes shared manifest through dispatch into five browsers\n'

capture --dry manifest:winget:install 'ITEM_JSON={"kind":"winget-app","id":"fixture","scope":"machine"}'
check test "$code" = 0
check test "${output#*'--id fixture --scope machine'}" != "$output"
printf 'PASS: winget:install appends declared scope\n'

capture --dry manifest:winget:install 'ITEM_JSON={"kind":"winget-app","id":"fixture"}'
check test "$code" = 0
check test "${output#*--scope}" = "$output"
printf 'PASS: winget:install without scope adds no flag\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"LANG","value":"en_US.UTF-8"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" = "$output"
check test "${output#*powershell -NoProfile -Command}" != "$output"
check test "${output#*'$root=[Microsoft.Win32.Registry]::CurrentUser'}" != "$output"
check test "${output#*'$name="LANG"'}" != "$output"
check test "${output#*'$mode="set"'}" != "$output"
check test "${output#*'$state="present"'}" != "$output"
check test "${output#*'OpenSubKey($sub,$true)'}" != "$output"
check test "${output#*DoNotExpandEnvironmentNames}" != "$output"
check test "${output#*SendMessageTimeout}" != "$output"
printf 'PASS: env:apply user scope set defaults to HKCU raw-read converge with broadcast\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","value":"x","scope":"system"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'env:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'$root=[Microsoft.Win32.Registry]::LocalMachine'}" != "$output"
check test "${output#*'Session Manager\Environment'}" != "$output"
printf 'PASS: env:apply system scope guards admin and targets HKLM\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","value":"%USERPROFILE%\\bin"}'
check test "$code" = 0
check test "${output#*RegistryValueKind]::ExpandString}" != "$output"
printf 'PASS: env:apply percent value infers REG_EXPAND_SZ\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"Path","value":"D:\\bin","mode":"prepend"}'
check test "$code" = 0
check test "${output#*RegistryValueKind]::ExpandString}" != "$output"
check test "${output#*'$mode="prepend"'}" != "$output"
check test "${output#*'(@($val)+$segs)'}" != "$output"
printf 'PASS: env:apply Path prepend infers ExpandString and inserts at head\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"PATH_APPEND_TEST","value":"D:\\bin","mode":"append"}'
check test "$code" = 0
check test "${output#*RegistryValueKind]::ExpandString}" = "$output"
check test "${output#*'$mode="append"'}" != "$output"
check test "${output#*'($segs+@($val))'}" != "$output"
printf 'PASS: env:append appends segment at tail\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"Path","value":"D:\\bin","state":"absent","mode":"prepend"}'
check test "$code" = 0
check test "${output#*'$state="absent"'}" != "$output"
check test "${output#*'DeleteValue($name,$false)'}" != "$output"
printf 'PASS: env:absent segment removal keeps DeleteValue path\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","state":"absent"}'
check test "$code" = 0
printf 'PASS: env:absent set mode needs no value\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X"}'
check test "$code" != 0
check test "${output#*"env:apply: value required for present/set"}" != "$output"
capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","state":"absent","mode":"prepend"}'
check test "$code" != 0
check test "${output#*"env:apply: value required for absent/prepend"}" != "$output"
printf 'PASS: env:apply enforces value presence per state and mode\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","value":"x","scope":"machine"}'
check test "$code" != 0
check test "${output#*"env:apply: unknown scope machine"}" != "$output"
capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","value":"x","mode":"merge"}'
check test "$code" != 0
check test "${output#*"env:apply: unknown mode merge"}" != "$output"
capture --dry manifest:env:apply 'ITEM_JSON={"kind":"env-var","name":"X","value":"x","state":"removed"}'
check test "$code" != 0
check test "${output#*"env:apply: unknown state removed"}" != "$output"
printf 'PASS: env:apply rejects unknown scope mode state\n'

capture --dry manifest:env:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'env: unknown kind scoop-app'}" != "$output"
printf 'PASS: env:apply self-validates kind\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"LANG","value":"notepad.exe"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" = "$output"
check test "${output#*powershell -NoProfile -Command}" != "$output"
check test "${output#*'$root=[Microsoft.Win32.Registry]::CurrentUser'}" != "$output"
check test "${output#*'CurrentVersion\Run"'}" != "$output"
check test "${output#*RunOnce}" = "$output"
check test "${output#*'$name=[string]$j.name'}" != "$output"
check test "${output#*'$state="present"'}" != "$output"
check test "${output#*'OpenSubKey($sub,$true)'}" != "$output"
check test "${output#*DoNotExpandEnvironmentNames}" != "$output"
printf 'PASS: startup:apply startup-run defaults to HKCU Run raw-read converge\n'
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"\"C:\\Program Files\\Clash Party.exe\""}'
check test "$code" = 0
check test "${output#*ConvertFrom-Json}" != "$output"
printf 'PASS: startup:apply free-form fields ride env JSON, quoted values survive\n'
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"x","state":"disabled"}'
check test "$code" = 0
check test "${output#*'StartupApproved\Run'}" != "$output"
check test "${output#*'[byte[]](3,0,0,0,0,0,0,0,0,0,0,0)'}" != "$output"
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-shortcut","name":"X","target":"C:\\t.exe","state":"disabled"}'
check test "$code" = 0
check test "${output#*'StartupApproved\StartupFolder'}" != "$output"
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"x","state":"disabled","scope":"system"}'
check test "$code" != 0
check test "${output#*'startup:apply: disabled requires user scope'}" != "$output"
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","state":"disabled"}'
check test "$code" = 0
check test "${output#*'StartupApproved\Run'}" != "$output"
check test "${output#*'$key.SetValue($name,$val,$wantKind)'}" = "$output"
printf 'PASS: startup:apply disabled writes StartupApproved marker, user scope only, marker-only without declared value\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"%SystemRoot%\\notepad.exe","once":true}'
check test "$code" = 0
check test "${output#*RunOnce}" != "$output"
check test "${output#*RegistryValueKind]::ExpandString}" != "$output"
printf 'PASS: startup:apply once selects RunOnce and percent infers REG_EXPAND_SZ\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"x","scope":"system"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'startup:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'$root=[Microsoft.Win32.Registry]::LocalMachine'}" != "$output"
printf 'PASS: startup:apply system scope guards admin and targets HKLM\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-shortcut","name":"fixture","target":"C:/Windows/System32/notepad.exe","args":"-v","workdir":"C:/"}'
check test "$code" = 0
check test "${output#*WScript.Shell}" != "$output"
check test "${output#*'GetFolderPath("Startup")'}" != "$output"
check test "${output#*'GetFolderPath("CommonStartup")'}" = "$output"
check test "${output#*'$name=[string]$j.name'}" != "$output"
check test "${output#*'$name+".lnk"'}" != "$output"
check test "${output#*'ExpandEnvironmentVariables($target)'}" != "$output"
check test "${output#*'target not found'}" != "$output"
check test "${output#*'$s.TargetPath=$target'}" != "$output"
check test "${output#*'$s.Arguments=$arg'}" != "$output"
check test "${output#*'$s.WorkingDirectory=$wd'}" != "$output"
printf 'PASS: startup:apply startup-shortcut converges lnk via WScript.Shell with target check\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-shortcut","name":"X","state":"absent"}'
check test "$code" = 0
check test "${output#*'$state="absent"'}" != "$output"
check test "${output#*'Remove-Item -LiteralPath $lnk -Force'}" != "$output"
printf 'PASS: startup:apply shortcut absent removes lnk\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","state":"absent"}'
check test "$code" = 0
check test "${output#*'DeleteValue($name,$false)'}" != "$output"
printf 'PASS: startup:apply run absent deletes value\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X"}'
check test "$code" != 0
check test "${output#*"startup:apply: value required for present startup-run"}" != "$output"
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-shortcut","name":"X"}'
check test "$code" != 0
check test "${output#*"startup:apply: target required for present startup-shortcut"}" != "$output"
printf 'PASS: startup:apply enforces value and target presence\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"x","scope":"machine"}'
check test "$code" != 0
check test "${output#*"startup:apply: unknown scope machine"}" != "$output"
capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"startup-run","name":"X","value":"x","state":"removed"}'
check test "$code" != 0
check test "${output#*"startup:apply: unknown state removed"}" != "$output"
printf 'PASS: startup:apply rejects unknown scope and state\n'

capture --dry manifest:startup:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'startup: unknown kind scoop-app'}" != "$output"
printf 'PASS: startup:apply self-validates kind\n'
capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"Utilities/fixture","target":"C:/Windows/System32/notepad.exe","args":"-v","workdir":"C:/"}'
check test "$code" = 0
check test "${output#*WScript.Shell}" != "$output"
check test "${output#*'GetFolderPath("Programs")'}" != "$output"
check test "${output#*'GetFolderPath("CommonPrograms")'}" = "$output"
check test "${output#*'$path+".lnk"'}" != "$output"
check test "${output#*'ExpandEnvironmentVariables($target)'}" != "$output"
check test "${output#*'target not found'}" != "$output"
check test "${output#*'New-Item -ItemType Directory -Path $dir -Force'}" != "$output"
check test "${output#*'$s.TargetPath=$target'}" != "$output"
check test "${output#*'$s.Arguments=$arg'}" != "$output"
check test "${output#*'$s.WorkingDirectory=$wd'}" != "$output"
printf 'PASS: shortcut:apply converges Programs lnk via WScript.Shell with dir creation\n'

capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"X","target":"C:/t.exe","scope":"system"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'shortcut:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'GetFolderPath("CommonPrograms")'}" != "$output"
printf 'PASS: shortcut:apply system scope guards admin and targets CommonPrograms\n'

capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"X","state":"absent"}'
check test "$code" = 0
check test "${output#*'$state="absent"'}" != "$output"
check test "${output#*'Remove-Item -LiteralPath $lnk -Force'}" != "$output"
printf 'PASS: shortcut:apply absent removes lnk\n'

capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"X"}'
check test "$code" != 0
check test "${output#*"shortcut:apply: target required for present"}" != "$output"
capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"X","target":"C:/t.exe","state":"removed"}'
check test "$code" != 0
check test "${output#*"shortcut:apply: unknown state removed"}" != "$output"
capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"menu-shortcut","path":"X","target":"C:/t.exe","scope":"machine"}'
check test "$code" != 0
check test "${output#*"shortcut:apply: unknown scope machine"}" != "$output"
printf 'PASS: shortcut:apply rejects missing target, unknown state and scope\n'

capture --dry manifest:shortcut:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'shortcut: unknown kind scoop-app'}" != "$output"
printf 'PASS: shortcut:apply self-validates kind\n'

capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"wuauserv","state":"disabled"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'service:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'SYSTEM\CurrentControlSet\Services'}" != "$output"
check test "${output#*'$want=4'}" != "$output"
check test "${output#*'service:apply: service not registered, skipped: $name'}" != "$output"
printf 'PASS: service:apply disabled converges Start=4 with admin guard\n'

capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"wuauserv","state":"automatic-delayed"}'
check test "$code" = 0
check test "${output#*'$want=2'}" != "$output"
check test "${output#*'$delayed=1'}" != "$output"
check test "${output#*'SetValue("DelayedAutoStart",$delayed'}" != "$output"
printf 'PASS: service:apply automatic-delayed sets Start=2 plus DelayedAutoStart=1\n'

capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"wuauserv","state":"manual"}'
check test "$code" = 0
check test "${output#*'$want=3'}" != "$output"
check test "${output#*'$delayed=0'}" != "$output"
printf 'PASS: service:apply manual maps Start=3 and clears delayed\n'

capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"X","state":"disabled","scope":"user"}'
check test "$code" != 0
check test "${output#*"service:apply: scope not supported"}" != "$output"
capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"X"}'
check test "$code" != 0
check test "${output#*"service:apply: state required"}" != "$output"
capture --dry manifest:service:apply 'ITEM_JSON={"kind":"windows-service","name":"X","state":"absent"}'
check test "$code" != 0
check test "${output#*"service:apply: unknown state absent"}" != "$output"
printf 'PASS: service:apply rejects scope, missing state, absent\n'

capture --dry manifest:service:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'service: unknown kind scoop-app'}" != "$output"
printf 'PASS: service:apply self-validates kind\n'

capture --dry manifest:task:apply 'ITEM_JSON={"kind":"windows-task","name":"\\Foo\\Bar","state":"disabled"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" != "$output"
check test "${output#*'task:apply: administrator required, rerun from an elevated terminal'}" != "$output"
check test "${output#*'Disable-ScheduledTask'}" != "$output"
check test "${output#*'task:apply: task not registered, skipped: $name'}" != "$output"
check test "${output#*'$tn=$name.Substring($i+1)'}" != "$output"
printf 'PASS: task:apply disabled disables machine task with admin guard\n'

capture --dry manifest:task:apply 'ITEM_JSON={"kind":"windows-task","name":"Bar","state":"enabled","scope":"user"}'
check test "$code" = 0
check test "${output#*'if ! net session'}" = "$output"
check test "${output#*'Enable-ScheduledTask'}" != "$output"
printf 'PASS: task:apply user scope skips admin guard\n'

capture --dry manifest:task:apply 'ITEM_JSON={"kind":"windows-task","name":"X","state":"absent"}'
check test "$code" != 0
check test "${output#*"task:apply: unknown state absent"}" != "$output"
capture --dry manifest:task:apply 'ITEM_JSON={"kind":"windows-task","name":"X","state":"disabled","scope":"machine"}'
check test "$code" != 0
check test "${output#*"task:apply: unknown scope machine"}" != "$output"
capture --dry manifest:task:apply 'ITEM_JSON={"kind":"scoop-app","name":"fixture"}'
check test "$code" != 0
check test "${output#*'task: unknown kind scoop-app'}" != "$output"
printf 'PASS: task:apply rejects unknown state scope and kind\n'

for receiver in windows-feature:set scoop:install winget:install apt:install yum:install choco:install acl:apply acl:lock env:apply link:apply logon-task:register registry:set service:apply shortcut:apply startup:apply task:apply browser:extension; do
  case "$receiver" in
    windows-feature:set) item='"kind":"windows-feature","feature":"fixture"' ;;
    env:apply) item='"kind":"env-var","name":"LANG","value":"en_US.UTF-8"' ;;
    acl:apply) item='"kind":"acl-path","path":"fixture-dir"' ;;
    acl:lock) item='"kind":"acl-lock","path":"fixture-dir"' ;;
    link:apply) item='"kind":"sym-link","src":"fixture/*"' ;;
    logon-task:register) item='"kind":"logon-task","name":"fixture","cmd":"fixture-cmd"' ;;
    scoop:install) item='"kind":"scoop-app","name":"fixture"' ;;
    winget:install) item='"kind":"winget-app","id":"fixture"' ;;
    registry:set) item='"kind":"registry-value","path":"HKLM\\SOFTWARE\\fixture","name":"v","value":"1"' ;;
    service:apply) item='"kind":"windows-service","name":"fixture","state":"manual"' ;;
    startup:apply) item='"kind":"startup-run","name":"fixture","value":"fixture-cmd"' ;;
    shortcut:apply) item='"kind":"menu-shortcut","path":"fixture-dir","target":"C:/fixture.exe"' ;;
    task:apply) item='"kind":"windows-task","name":"fixture","state":"disabled"' ;;
    browser:extension) item='"kind":"browser-extension","id":"ddkjiahejlhfcafbddmgiahcphecmpfh"' ;;
    *) item="\"kind\":\"$receiver-package\",\"name\":\"fixture\"" ;;
  esac
  capture --dry "manifest:$receiver" "ITEM_JSON={$item,\"continue_on_error\":false}" CONTINUE_ON_ERROR=true
  check test "$code" = 0
  check test "${output#*'|| {'}" = "$output"
  capture --dry "manifest:$receiver" "ITEM_JSON={$item,\"continue_on_error\":true}" CONTINUE_ON_ERROR=false 'FAIL_LOG=fixture log'
  check test "$code" = 0
  check test "${output#*'>> "fixture log"'}" != "$output"
  capture --dry "manifest:$receiver" "ITEM_JSON={$item}" CONTINUE_ON_ERROR=true
  check test "$code" = 0
  check test "${output#*manifest-dispatch-faillog}" != "$output"
  printf 'PASS: %s precedence and FAIL_LOG dry-run only\n' "$receiver"
done
