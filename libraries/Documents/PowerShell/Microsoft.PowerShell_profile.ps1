#################### Custom ####################

# Changing the default encoding
chcp 65001 > $null
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
$PSDefaultParameterValues['*:Encoding'] = 'utf8'
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Environment Variables
$Env:HTTP_PROXY = 'http://127.0.0.1:7890'
$Env:HTTPS_PROXY = 'http://127.0.0.1:7890'
$Env:ALL_PROXY = 'http://127.0.0.1:7890'
$Env:EDITOR = 'vim'
$Env:OPENCODE_EXPERIMENTAL = 'true'
$Env:CLAUDE_CODE_GIT_BASH_PATH = "$Env:USERPROFILE\scoop\apps\git\current\bin\bash.exe"
$Env:OPENAI_API_KEY = 'apikey'
$Env:ANTHROPIC_AUTH_TOKEN = 'apikey'
#$Env:GITHUB_TOKEN = ''
#if (Test-Path -Path \\.\pipe\docker_engine) { $Env:DOCKER_HOST = 'npipe:////./pipe/docker_engine' }
#$Env:PYTHONSTARTUP = "$Env:USERPROFILE/.config/pythonrc.py"
#$Env:PATH += ";$Env:APPDATA\.emacs.d\bin"
#$Env:PATH += ";$Env:USERPROFILE\.local\bin"
#$Env:PATH += ";$Env:USERPROFILE\go\bin"
#$Env:PATH += ";$Env:GIT_INSTALL_ROOT\usr\bin"
#$Env:PATH = "$Env:LOCALAPPDATA\mise\shims;$Env:PATH"
if (Get-Command Enable-Dotenv -ErrorAction SilentlyContinue) { Enable-Dotenv; $Dotenv.SafeMode = False }
if (Get-Command direnv -ErrorAction SilentlyContinue) { $Env:HOME = $HOME; Invoke-Expression "$(direnv hook pwsh)" }
if (Get-Command micromamba -ErrorAction SilentlyContinue) { $Env:MAMBA_EXE = which micromamba; $Env:MAMBA_ROOT_PREFIX = "$Env:USERPROFILE\micromamba" }

# Aliases
Remove-Item Alias:cat # Remove some builtin aliases
Remove-Item Alias:cp
Remove-Item Alias:echo
Remove-Item Alias:ls
Remove-Item Alias:mv
Remove-Item Alias:pwd
Remove-Item Alias:rm
Remove-Item Alias:type
Remove-Item Function:mkdir

# ======= Interactive Shell =======
if (-not [Environment]::UserInteractive -or
    -not $Host.UI.SupportsVirtualTerminal -or
    [Console]::IsOutputRedirected) {
    return
}

if ($PSVersionTable.PSEdition -eq "Core") {
    # Enable Predictive IntelliSense (require PSReadLine 2.1+)
    Set-PSReadLineOption `
        -PredictionViewStyle ListView `
        -HistorySaveStyle SaveIncrementally `
        -HistorySavePath $Env:USERPROFILE\Documents\PowerShell\ConsoleHost_history.txt `
        -PredictionSource HistoryAndPlugin `
        -MaximumHistoryCount 131072

    # Dynamic help (require PSReadLine 2.2+)
    Set-PSReadLineKeyHandler -Chord 'F1' -Function ShowCommandHelp
    Set-PSReadLineKeyHandler -chord 'Ctrl+l' -Function ShowParameterHelp
    Set-PSReadLineKeyHandler -Chord 'Ctrl+k' -Function SelectCommandArgument
    Set-PSReadLineKeyHandler -Chord 'Tab' -ScriptBlock {
        $content = ""
        $index = 0
        [Microsoft.PowerShell.PSConsoleReadLine]::TabCompleteNext()
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref] $content, [ref] $index)
        [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert($content.Replace('\','/'))
        [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($index)
    }

}

# Applications
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}

if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& {
        $hook = if ($PSVersionTable.PSVersion.Major -lt 6) { 'prompt' } else { 'pwd' }
    (zoxide init --hook $hook powershell | Out-String)
    })
    if (Test-Path "$HOME/.zlua") {
        zoxide import --from=z "$HOME/.zlua"
    }
}

if (Get-Command mise -ErrorAction SilentlyContinue) {
    # workaround for https://github.com/jdx/mise/discussions/4839 and https://github.com/jdx/mise/discussions/4151
    # --shims supports both powershell 5 and 7
    # Invoke-Expression (& { (mise activate pwsh | Out-String) })
    (&mise activate pwsh --shims) | Out-String | Invoke-Expression
}

if (Get-Command vfox -ErrorAction SilentlyContinue) { Invoke-Expression "$(vfox activate pwsh)" }

if ([Environment]::GetEnvironmentVariable('MAMBA_EXE') -and (Test-Path -Path $env:MAMBA_EXE)) {
    (& $env:MAMBA_EXE 'shell' 'hook' -s 'powershell' -r $env:MAMBA_ROOT_PREFIX) | Out-String | Invoke-Expression
}

$Env:YAZI_FILE_ONE = "$Env:GIT_INSTALL_ROOT\usr\bin\file.exe"
function yy {
    $tmp = [System.IO.Path]::GetTempFileName()
    yazi $args --cwd-file="$tmp"
    $cwd = Get-Content -Path $tmp
    if (-not [String]::IsNullOrEmpty($cwd) -and $cwd -ne $PWD.Path) {
        Set-Location -Path $cwd
    }
    Remove-Item -Path $tmp
}

if (Test-Path "$HOME\.x-cmd.root\local\data\pwsh\_index.ps1") { Set-ExecutionPolicy Bypass -Scope Process; . "$HOME\.x-cmd.root\local\data\pwsh\_index.ps1" };  # boot up x-cmd.

# if (Get-Command wt -ErrorAction SilentlyContinue) { Invoke-Expression "$(wt config shell init powershell)" }

if (Get-Command -Name "goose" -ErrorAction SilentlyContinue) {
    Invoke-Expression "$(goose term init powershell)"
}

if (Get-Command -Name "Set-PsFzfOption" -ErrorAction SilentlyContinue) {
    Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t'
    Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r'
}

Clear-Host
