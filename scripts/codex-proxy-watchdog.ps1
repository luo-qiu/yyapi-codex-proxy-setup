[CmdletBinding()]
param(
    [string]$ProxyScriptPath = (Join-Path $env:USERPROFILE ".codex\yyapi_proxy.py"),
    [int]$ProxyPort = 17891,
    [string]$ProxyHost = "127.0.0.1",
    [int]$PollSeconds = 3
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

function Test-CodexRunning {
    $process = Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -like "*Codex*" } |
        Select-Object -First 1
    return $null -ne $process
}

function Test-ProxyListening {
    try {
        $listener = Get-NetTCPConnection -LocalAddress $ProxyHost -LocalPort $ProxyPort -State Listen -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($listener) {
            return $true
        }
    }
    catch {
    }

    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $connectTask = $client.ConnectAsync($ProxyHost, $ProxyPort)
        if ($connectTask.Wait(500)) {
            return $client.Connected
        }
        return $false
    }
    catch {
        return $false
    }
    finally {
        $client.Dispose()
    }
}

function Start-Proxy {
    param([object]$Runner)

    if (-not (Test-Path $ProxyScriptPath)) {
        throw "Proxy script not found: $ProxyScriptPath"
    }

    $arguments = @($Runner.Arguments + @($ProxyScriptPath))
    return Start-Process `
        -FilePath $Runner.Executable `
        -ArgumentList $arguments `
        -WindowStyle Hidden `
        -PassThru
}

$runner = Resolve-PythonRunner
$proxyProcess = $null

while ($true) {
    $codexRunning = Test-CodexRunning
    $proxyListening = Test-ProxyListening

    if ($codexRunning -and -not $proxyListening) {
        if (-not $proxyProcess -or $proxyProcess.HasExited) {
            $proxyProcess = Start-Proxy -Runner $runner
        }
    }

    if (-not $codexRunning -and $proxyProcess -and -not $proxyProcess.HasExited) {
        Stop-Process -Id $proxyProcess.Id -Force
        $proxyProcess = $null
    }

    Start-Sleep -Seconds $PollSeconds
}
