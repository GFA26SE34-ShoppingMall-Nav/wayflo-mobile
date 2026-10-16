param(
    [Parameter(Mandatory)][ValidateSet('usb', 'emulator', 'wifi', 'production')][string]$Mode,
    [ValidateSet('run', 'build', 'check')][string]$Action = 'run',
    [string]$DeviceId,
    [string]$FlutterCommand = 'flutter',
    [string]$AdbCommand = 'adb'
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
Push-Location $repoRoot
try {
    $envName = if ($Mode -eq 'production') { 'production' } else { "android-$Mode" }
    $envPath = "env/$envName.json"
    if (!(Test-Path -LiteralPath $envPath)) {
        throw "Missing $envPath. Copy env/$envName.example.json and fill in your local settings."
    }
    $config = Get-Content -LiteralPath $envPath -Raw | ConvertFrom-Json
    $apiUri = $null
    if (![Uri]::TryCreate($config.API_BASE_URL, [UriKind]::Absolute, [ref]$apiUri) -or
        $apiUri.Scheme -notin @('http', 'https') -or !$apiUri.Host -or
        $apiUri.UserInfo -or $apiUri.Query -or $apiUri.Fragment -or $apiUri.AbsolutePath -ne '/') {
        throw 'API_BASE_URL must be an HTTP(S) origin without credentials, path, query or fragment.'
    }
    if ($Mode -eq 'usb' -and $apiUri.Host -notin @('localhost', '127.0.0.1')) {
        throw 'USB mode requires localhost or 127.0.0.1.'
    }
    if ($Mode -eq 'emulator' -and $apiUri.Host -ne '10.0.2.2') {
        throw 'Android emulator mode requires 10.0.2.2.'
    }
    if ($Mode -eq 'wifi' -and $apiUri.Host -in @('localhost', '127.0.0.1', '10.0.2.2')) {
        throw 'Wi-Fi mode requires the LAN IP/hostname of the backend computer.'
    }
    if ($Mode -eq 'production' -and ($apiUri.Scheme -ne 'https' -or $apiUri.IsLoopback -or $apiUri.Host -eq 'api.example.com')) {
        throw 'Production requires a real HTTPS backend origin.'
    }
    Write-Host "Mode: $Mode | API: $($apiUri.GetLeftPart([UriPartial]::Authority))"
    if ($Action -eq 'check') { return }
    $deviceArgs = @()
    if ($DeviceId) { $deviceArgs = @('-d', $DeviceId) }
    if ($Mode -eq 'usb') {
        $adbArgs = @()
        if ($DeviceId) { $adbArgs = @('-s', $DeviceId) }
        & $AdbCommand @adbArgs reverse "tcp:$($apiUri.Port)" "tcp:$($apiUri.Port)"
        if ($LASTEXITCODE -ne 0) { throw 'adb reverse failed. Connect/unlock the phone and select one DeviceId.' }
    }
    $buildMode = if ($Mode -eq 'production') { '--release' } else { '--debug' }
    if ($Action -eq 'build') {
        & $FlutterCommand build apk $buildMode "--dart-define-from-file=$envPath"
    } else {
        & $FlutterCommand run @deviceArgs $buildMode "--dart-define-from-file=$envPath"
    }
    if ($LASTEXITCODE -ne 0) { throw 'Flutter command failed.' }
} finally {
    Pop-Location
}
