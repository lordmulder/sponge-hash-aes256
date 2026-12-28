#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

function Format-Time {
    param(
        [Parameter(Mandatory)]
        [double]$Value
    )
    $Value.ToString("F1", [System.Globalization.CultureInfo]::InvariantCulture)
}

Set-Location (Split-Path -Parent $PSScriptRoot)
if ($IsLinux) {
    while ([int](ps -o nice= -p $PID).Trim() -gt -15) {
        sudo renice -n -15 -p $PID
    }
}

$results = @{}

foreach ($version in @("1.90.0", "1.101.0")) {
    Write-Host "`n=== Building with Rust $version ===" -ForegroundColor Cyan
    $medians = @()

    $env:RUSTFLAGS = "-Dwarnings -Ctarget-cpu=x86-64-v3 -Copt-level=3 -Ccodegen-units=1 -Cdebuginfo=none -Cpanic=abort"
    $env:SPONGE256SUM_SELFTEST_PASSES = $null

    cargo "+$version" clean
    cargo "+$version" build --release
    if ($LASTEXITCODE -ne 0) {
        throw "Build failed for Rust $version (exit code: $LASTEXITCODE)"
    }

    $binary = Join-Path (Get-Location) "target\release\sponge256sum"
    if ($IsWindows) {
        $binary += '.exe'
    }

    & "$binary" --version

    for ($run = 0; $run -le 10; $run++) {
        if ($run -lt 1) {
            Write-Host ("Warm-up pass in progress, please wait..." -f $run)
        } else {
            Write-Host ("Run {0,2} of 10 in progress, please wait..." -f $run)
        }

        $psi = [System.Diagnostics.ProcessStartInfo]::new()
        $psi.FileName = $binary
        $psi.Arguments = "-T"
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.CreateNoWindow = $true

        $process = [System.Diagnostics.Process]::new()
        $process.StartInfo = $psi
        if (-not $process.Start()) {
            throw "Failed to start process: $binary"
        }

        if ($IsWindows) {
            $process.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::High
        }

        $stdout = $process.StandardOutput.ReadToEnd()
        $process.WaitForExit()

        if ($process.ExitCode -ne 0) {
            throw "Execution failed (exit code: $($process.ExitCode))"
        }

        if ($run -ge 1) {
            if ($stdout -match 'Median execution time:\s*(\d+(?:\.\d+)?)\s+seconds') {
                $median = [double]::Parse($Matches[1], [System.Globalization.CultureInfo]::InvariantCulture)
                $medians += $median
            }
            else {
                throw "Could not find median execution time for Rust $version"
            }
        }

        $process.Dispose()
    }

    $minimum = ($medians | Measure-Object -Minimum).Minimum
    $results[$version] = $minimum
    Write-Host "Minimum execution time: $(Format-Time $minimum)" -ForegroundColor Yellow
}

Write-Host "`n=== RESULTS ===" -ForegroundColor Cyan

foreach ($key in $results.Keys) {
    Write-Host "$($key.PadLeft(7)) -> $((Format-Time $results[$key]).PadLeft(4))"
}
