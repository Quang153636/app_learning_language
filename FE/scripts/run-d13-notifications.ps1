param([switch]$Install)

$ErrorActionPreference = 'Stop'
$device = '127.0.0.1:7555'
$endpoint = 'http://127.0.0.1:3011/api/v1'
$defines = @(
    '--dart-define=LINGOLENS_ENABLE_LOCAL_API=true'
    '--dart-define=LINGOLENS_D11_TEST_INSTANCE=true'
    '--dart-define=LINGOLENS_D13_NOTIFICATIONS=true'
    "--dart-define=LINGOLENS_API_BASE_URL=$endpoint"
    '--dart-define=LINGOLENS_ENABLE_UI_PREVIEW=false'
)

function Invoke-Checked {
    param([string]$Command, [string[]]$CommandArguments)
    & $Command @CommandArguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Command exited with code $LASTEXITCODE"
    }
}

try {
    $null = Invoke-WebRequest -UseBasicParsing -Uri "$endpoint/health/ready" -TimeoutSec 5
} catch {
    throw 'Backend 3011 chưa sẵn sàng. Chạy node scripts/d11-sandbox.cjs serve-inbox từ BE/be-db trước.'
}

Push-Location (Join-Path $PSScriptRoot '..')
try {
    Invoke-Checked adb @('connect', $device)
    Invoke-Checked adb @('-s', $device, 'reverse', 'tcp:3011', 'tcp:3011')
    if ($Install) {
        Invoke-Checked flutter (@('build', 'apk', '--debug', '--no-pub') + $defines)
        Invoke-Checked adb @('-s', $device, 'install', '-r', 'build/app/outputs/flutter-apk/app-debug.apk')
        Invoke-Checked adb @('-s', $device, 'shell', 'am', 'start', '-n', 'com.example.app_learning_language/.MainActivity')
    } else {
        Invoke-Checked flutter (@('run', '--debug', '--no-pub', '-d', $device) + $defines)
    }
} finally {
    Pop-Location
}
