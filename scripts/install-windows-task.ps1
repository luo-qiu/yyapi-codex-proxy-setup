[CmdletBinding()]
param(
    [string]$TaskName = "YYAPI Codex Proxy",
    [string]$ProxyScriptPath = (Join-Path $env:USERPROFILE ".codex\yyapi_proxy.py"),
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
            return [pscustomobject]@{
                Executable = $pythonwExe
                Arguments = @()
                DisplayPath = $pythonwExe
            }
        }
        return [pscustomobject]@{
            Executable = $pythonExe
            Arguments = @()
            DisplayPath = $pythonExe
        }
    }

    $pyCommand = Get-Command py -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($pyCommand -and (Test-CommandRuns -Command $pyCommand.Source -Arguments @("-3", "--version"))) {
        return [pscustomobject]@{
            Executable = $pyCommand.Source
            Arguments = @("-3")
            DisplayPath = "$($pyCommand.Source) -3"
        }
    }

    $pythonRoots = Join-Path $env:LOCALAPPDATA "Programs\Python"
    $pythonCandidates = Get-ChildItem -Path $pythonRoots -Filter python.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending
    foreach ($candidate in $pythonCandidates) {
        if (Test-CommandRuns -Command $candidate.FullName -Arguments @("--version")) {
            $pythonwExe = Join-Path (Split-Path -Parent $candidate.FullName) "pythonw.exe"
            if (Test-Path $pythonwExe) {
                return [pscustomobject]@{
                    Executable = $pythonwExe
                    Arguments = @()
                    DisplayPath = $pythonwExe
                }
            }
            return [pscustomobject]@{
                Executable = $candidate.FullName
                Arguments = @()
                DisplayPath = $candidate.FullName
            }
        }
    }

    throw "No usable Python runner found. Install Python, or make python/py available in PATH."
}

function Format-TaskArgument {
    param([string]$Value)

    if ($Value -match '[\s"]') {
        return '"' + ($Value -replace '"', '\"') + '"'
    }
    return $Value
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

$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceScript = Join-Path $repoRoot "yyapi_proxy.py"
if (-not (Test-Path $sourceScript)) {
    throw "Cannot find yyapi_proxy.py next to this repository."
}

$targetDirectory = Split-Path -Parent $ProxyScriptPath
New-Item -ItemType Directory -Path $targetDirectory -Force | Out-Null
Copy-Item -LiteralPath $sourceScript -Destination $ProxyScriptPath -Force

$runner = Resolve-PythonRunner
$argumentList = @($runner.Arguments + @($ProxyScriptPath)) | ForEach-Object { Format-TaskArgument $_ }
$taskArguments = $argumentList -join " "

$existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($existingTask) {
    try {
        Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    }
    catch {
    }
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

$currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$action = New-ScheduledTaskAction -Execute $runner.Executable -Argument $taskArguments
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $currentUser
$principal = New-ScheduledTaskPrincipal -UserId $currentUser -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Principal $principal `
    -Settings $settings `
    -Description "Start the local YYAPI Codex filtering proxy when the current user logs in." |
    Out-Null

Start-ScheduledTask -TaskName $TaskName
Start-Sleep -Seconds 2

$task = Get-ScheduledTask -TaskName $TaskName
$endpoint = Test-ProxyEndpoint -Url $VerifyUrl

Write-Host "TaskName: $TaskName"
Write-Host "PythonPath: $($runner.DisplayPath)"
Write-Host "ProxyScriptPath: $ProxyScriptPath"
Write-Host "TaskState: $($task.State)"
if ($endpoint.Responded) {
    Write-Host "ModelsEndpointResponded: True (HTTP $($endpoint.StatusCode))"
}
else {
    Write-Host "ModelsEndpointResponded: False"
}
