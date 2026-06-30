[CmdletBinding()]
param(
    [string]$TaskName = "YYAPI Codex Proxy Watchdog",
    [string]$OldTaskName = "YYAPI Codex Proxy",
    [string]$ProxyScriptPath = (Join-Path $env:USERPROFILE ".codex\yyapi_proxy.py"),
    [string]$WatchdogScriptPath = (Join-Path $env:USERPROFILE ".codex\codex-proxy-watchdog.ps1"),
    [string]$VerifyUrl = "http://127.0.0.1:17891/v1/models"
)

$ErrorActionPreference = "Stop"

function Test-CommandRuns {
    param(
        [string]$Command,
        [string[]]$Arguments
    )

    try {
        $output = & $Command @Arguments 2>&1
        return $LASTEXITCODE -eq 0
    }
    catch {
        return $false
    }
}

function Resolve-PythonRunner {
    $pythonCommand = Get-Command python -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pythonCommand -and (Test-CommandRuns -Command $pythonCommand.Source -Arguments @("--version"))) {
        $pythonExe = $pythonCommand.Source
        $pythonwExe = Join-Path (Split-Path -Parent $pythonExe) "pythonw.exe"
        if (Test-Path $pythonwExe) {
            return $pythonwExe
        }
        return $pythonExe
    }

    $pyCommand = Get-Command py -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pyCommand -and (Test-CommandRuns -Command $pyCommand.Source -Arguments @("-3", "--version"))) {
        return "$($pyCommand.Source) -3"
    }

    $pythonRoots = Join-Path $env:LOCALAPPDATA "Programs\Python"
    $pythonCandidates = Get-ChildItem -Path $pythonRoots -Filter python.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending
    foreach ($candidate in $pythonCandidates) {
        if (Test-CommandRuns -Command $candidate.FullName -Arguments @("--version")) {
            $pythonwExe = Join-Path (Split-Path -Parent $candidate.FullName) "pythonw.exe"
            if (Test-Path $pythonwExe) {
                return $pythonwExe
            }
            return $candidate.FullName
        }
    }

    return "not found"
}

function Test-ProxyEndpoint {
    param([string]$Url)

    for ($attempt = 1; $attempt -le 12; $attempt++) {
        try {
            $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            return [pscustomobject]@{
                Responded = $true
                StatusCode = [int]$response.StatusCode
            }
        }
        catch {
            $response = $_.Exception.Response
            if ($response -and $response.StatusCode) {
                return [pscustomobject]@{
                    Responded = $true
                    StatusCode = [int]$response.StatusCode
                }
            }
            Start-Sleep -Seconds 1
        }
    }

    return [pscustomobject]@{
        Responded = $false
        StatusCode = $null
    }
}

function Format-TaskArgument {
    param([string]$Value)

    if ($Value -match '[\s"]') {
        return '"' + ($Value -replace '"', '\"') + '"'
    }
    return $Value
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceProxyScript = Join-Path $repoRoot "yyapi_proxy.py"
$sourceWatchdogScript = Join-Path $repoRoot "scripts\codex-proxy-watchdog.ps1"
if (-not (Test-Path $sourceProxyScript)) {
    throw "Cannot find yyapi_proxy.py next to this repository."
}
if (-not (Test-Path $sourceWatchdogScript)) {
    throw "Cannot find scripts\codex-proxy-watchdog.ps1 in this repository."
}

$targetDirectory = Split-Path -Parent $ProxyScriptPath
New-Item -ItemType Directory -Path $targetDirectory -Force | Out-Null
Copy-Item -LiteralPath $sourceProxyScript -Destination $ProxyScriptPath -Force
Copy-Item -LiteralPath $sourceWatchdogScript -Destination $WatchdogScriptPath -Force

$oldTaskStatus = "not found"
$oldTask = Get-ScheduledTask -TaskName $OldTaskName -ErrorAction SilentlyContinue
if ($oldTask) {
    try {
        Stop-ScheduledTask -TaskName $OldTaskName -ErrorAction SilentlyContinue
    }
    catch {
    }
    Disable-ScheduledTask -TaskName $OldTaskName | Out-Null
    $oldTaskStatus = "disabled"
}

$existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($existingTask) {
    try {
        Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    }
    catch {
    }
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

$powershellExe = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
if (-not (Test-Path $powershellExe)) {
    $powershellExe = "powershell.exe"
}

$taskArguments = @(
    "-NoProfile",
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    $WatchdogScriptPath
) | ForEach-Object { Format-TaskArgument $_ }

$currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$action = New-ScheduledTaskAction -Execute $powershellExe -Argument ($taskArguments -join " ")
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $currentUser
$principal = New-ScheduledTaskPrincipal -UserId $currentUser -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -MultipleInstances IgnoreNew `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Principal $principal `
    -Settings $settings `
    -Description "Watch Codex Desktop and run the local YYAPI filtering proxy only while Codex is running." |
    Out-Null

Start-ScheduledTask -TaskName $TaskName
Start-Sleep -Seconds 3

$task = Get-ScheduledTask -TaskName $TaskName
$endpoint = Test-ProxyEndpoint -Url $VerifyUrl
$pythonPath = Resolve-PythonRunner

Write-Host "TaskName: $TaskName"
Write-Host "WatchdogScriptPath: $WatchdogScriptPath"
Write-Host "ProxyScriptPath: $ProxyScriptPath"
Write-Host "PythonPath: $pythonPath"
Write-Host "OldTaskStatus: $oldTaskStatus"
Write-Host "TaskState: $($task.State)"
if ($endpoint.Responded) {
    Write-Host "ModelsEndpointResponded: True (HTTP $($endpoint.StatusCode))"
}
else {
    Write-Host "ModelsEndpointResponded: False"
}
