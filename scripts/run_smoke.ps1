#requires -Version 7.0
param(
    [string]$GodotExecutable = "",
    [switch]$Headless,
    [switch]$VerboseGodot,
    [switch]$DummyAudio,
    [ValidateSet("flow", "ui", "persistence", "transitions", "audio", "localization", "all")]
    [string]$Suite = "flow",
    [string]$Scene = "res://core/debug/phase0_smoke_runner.tscn"
)
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot

function Find-Godot([string]$Executable) {
    # Never substitute a different installation for an explicitly selected engine.
    $candidates = if ($Executable) { $Executable } elseif ($env:GODOT_BIN) { $env:GODOT_BIN } else {
        'godot4', 'godot', 'C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe'
    }
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            $resolved = (Get-Item -LiteralPath $candidate).FullName
        } elseif ($candidate -notmatch '[/\\]' -and $candidate -notmatch '[*?\[\]]') {
            $resolved = (Get-Command $candidate -CommandType Application -ErrorAction SilentlyContinue).Source
        } else { continue }
        if (!$resolved) { continue }
        if ([IO.Path]::GetExtension($resolved) -eq '.cmd') {
            $wrapper = [IO.File]::ReadAllText($resolved)
            if ($wrapper -notmatch '"([^"\r\n]+\.exe)"') { throw "Pass the Godot EXE with -GodotExecutable. Unsupported wrapper: $resolved" }
            $resolved = $Matches[1]
        }
        if (Test-Path -LiteralPath $resolved -PathType Leaf) { return (Get-Item -LiteralPath $resolved).FullName }
    }
    throw "Godot not found ($($candidates -join ', ')). Set -GodotExecutable or GODOT_BIN."
}

function Get-GodotVersion([string]$Executable) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $Executable
    $info.Arguments = '--version'
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $info
    try {
        $null = $process.Start()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit(10000)) { $process.Kill(); $process.WaitForExit(); throw 'Godot --version timed out after 10 seconds.' }
        $version = $stdout.GetAwaiter().GetResult().Trim()
        $errors = $stderr.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0 -or $version -notmatch '^4\.7\.2\.stable(?:\.|$)' -or $errors -match 'ERROR') {
            throw "Expected Godot 4.7.2 stable, got $version ($Executable). Set -GodotExecutable or GODOT_BIN. $errors"
        }
    } finally { $process.Dispose() }
    return $version
}

$resolvedExecutable = Find-Godot $GodotExecutable
Write-Host "Godot $(Get-GodotVersion $resolvedExecutable) ($resolvedExecutable)"
# Isolate the child before any autoload reads or writes user data.
$runRoot = Join-Path $projectRoot (".local/smoke/" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $runRoot -Force | Out-Null
$startInfo = [System.Diagnostics.ProcessStartInfo]::new()
$startInfo.FileName = $resolvedExecutable
$startInfo.WorkingDirectory = $projectRoot
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $Headless.IsPresent
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
foreach ($argument in @("--path", $projectRoot, "--scene", $Scene, "--max-fps", "60")) { $startInfo.ArgumentList.Add($argument) }
if ($Headless) { $startInfo.ArgumentList.Add("--headless") }
if ($VerboseGodot) { $startInfo.ArgumentList.Add("--verbose") }
if ($DummyAudio) {
    $startInfo.ArgumentList.Add("--audio-driver")
    $startInfo.ArgumentList.Add("Dummy")
}
$startInfo.Environment["APPDATA"] = Join-Path $runRoot "AppData"
$startInfo.Environment["LOCALAPPDATA"] = Join-Path $runRoot "LocalAppData"
$startInfo.Environment["XDG_DATA_HOME"] = Join-Path $runRoot "data"
$startInfo.Environment["XDG_CONFIG_HOME"] = Join-Path $runRoot "config"
$startInfo.Environment["GAME_TEMPLATE_SMOKE_ISOLATED"] = "1"
$startInfo.Environment["GAME_TEMPLATE_SMOKE_SUITE"] = $Suite
$process = [System.Diagnostics.Process]::new()
$process.StartInfo = $startInfo
$null = $process.Start()
$stdoutTask = $process.StandardOutput.ReadToEndAsync()
$stderrTask = $process.StandardError.ReadToEndAsync()
if (-not $process.WaitForExit(90000)) {
    $process.Kill($true)
    throw "Smoke timed out. Artifacts: $runRoot"
}
$stdout = $stdoutTask.GetAwaiter().GetResult()
$stderr = $stderrTask.GetAwaiter().GetResult()
[IO.File]::WriteAllText((Join-Path $runRoot "stdout.log"), $stdout)
[IO.File]::WriteAllText((Join-Path $runRoot "stderr.log"), $stderr)
Write-Host $stdout
if ($stderr) { Write-Host $stderr }
$results = @(Get-ChildItem -LiteralPath $runRoot -Filter phase0_smoke_result.txt -File -Recurse)
if ($process.ExitCode -ne 0 -or ($stdout + "`n" + $stderr) -match '(?m)^(SCRIPT ERROR|ERROR):|^WARNING:.*ObjectDB.*leaked' -or $results.Count -ne 1 -or (Get-Content -LiteralPath $results[0].FullName -Raw).Trim() -ne "PASS") {
    throw "Smoke failed (exit $($process.ExitCode)). Artifacts: $runRoot"
}
Write-Host "PASS ($Suite). Artifacts: $runRoot"
