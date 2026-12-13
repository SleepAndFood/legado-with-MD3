# 统一构建入口：固化 JDK/SDK/Git 环境后调 gradlew，避免每个会话重设环境变量。
#
# 用法（在仓库任意位置均可，脚本自行定位仓库根）：
#   .\scripts\build.ps1                                      # 默认 :app:compileAppCoreDebugKotlin
#   .\scripts\build.ps1 ':app:compileAppCoreDebugKotlin' ':app:compileAppComicDebugKotlin'
#   .\scripts\build.ps1 ':app:assembleAppCoreDebug'          # 出 APK
#   .\scripts\build.ps1 'testAppCoreDebugUnitTest' --tests 'io.legado.app.help.readaloud.*'
#   .\scripts\build.ps1 -Lint                                # :app:lintAppCoreDebug + --offline
#
# 为什么不裸调 gradlew.bat：缺 git 时 module.publication 插件在配置阶段直接失败
# （A problem occurred starting process 'command 'git''），这里把 Git 加进 PATH。
# 环境路径与 docs/构建环境.md 一致；换机器只改下面三行。
[CmdletBinding()]
param(
    [switch]$Lint,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GradleArgs
)

$ErrorActionPreference = 'Stop'

$env:JAVA_HOME = 'D:\android-sdk\jdk-extract\jdk-21.0.12.1+1'
$env:ANDROID_HOME = 'D:\android-sdk'
$gitDir = 'D:\application\Git\cmd'

if (-not (Test-Path -LiteralPath "$env:JAVA_HOME\bin\java.exe")) {
    throw "JAVA_HOME 无效：$env:JAVA_HOME（见 docs/构建环境.md）"
}
if (-not (Test-Path -LiteralPath $env:ANDROID_HOME)) {
    throw "ANDROID_HOME 无效：$env:ANDROID_HOME"
}
if (Test-Path -LiteralPath $gitDir) {
    $env:PATH = "$gitDir;$env:PATH"
}

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $repoRoot

$allArgs = @()
if ($Lint) {
    $allArgs += ':app:lintAppCoreDebug'
    $allArgs += '--offline'
}
if ($GradleArgs) {
    $allArgs += $GradleArgs
}
if (-not $Lint -and -not ($GradleArgs | Where-Object { $_ -notlike '-*' })) {
    $allArgs += ':app:compileAppCoreDebugKotlin'
}
# 配置缓存在本工程与 KSP/模块插件组合下不稳，统一关闭（与验证闸口口径一致）
$allArgs += '--no-configuration-cache'

Write-Host "gradlew $($allArgs -join ' ')" -ForegroundColor Cyan
& "$repoRoot\gradlew.bat" @allArgs
exit $LASTEXITCODE