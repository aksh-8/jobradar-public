$ErrorActionPreference = "Stop"
$root = Join-Path (Split-Path -Parent $PSScriptRoot) "private\ollama"
$binary = Join-Path $root "runtime\ollama.exe"
if (-not (Test-Path -LiteralPath $binary)) {
    throw "Extract the official Ollama Windows ZIP into $root\runtime"
}
$env:OLLAMA_HOST = "127.0.0.1:11434"
$env:OLLAMA_MODELS = Join-Path $root "models"
$env:OLLAMA_TMPDIR = Join-Path $root "temp"
$env:TEMP = $env:OLLAMA_TMPDIR
$env:TMP = $env:OLLAMA_TMPDIR
$env:OLLAMA_NUM_PARALLEL = "1"
$env:OLLAMA_MAX_LOADED_MODELS = "1"
$env:OLLAMA_KEEP_ALIVE = "0"
$env:OLLAMA_NO_CLOUD = "1"
New-Item -ItemType Directory -Force $env:OLLAMA_MODELS, $env:OLLAMA_TMPDIR | Out-Null
[System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = "Idle"
$server = Start-Process -FilePath $binary -ArgumentList 'serve' -WindowStyle Hidden -PassThru
$server.PriorityClass = "Idle"
try {
    while (-not $server.HasExited) {
        foreach ($runner in (Get-Process llama-server -ErrorAction SilentlyContinue)) {
            try {
                $runtimePrefix = (Join-Path $root 'runtime') + '\'
                if ($runner.Path -and $runner.Path.StartsWith($runtimePrefix, [StringComparison]::OrdinalIgnoreCase) -and
                    $runner.PriorityClass -ne "Idle") {
                    $runner.PriorityClass = "Idle"
                }
            } catch [System.InvalidOperationException] {
                # The model worker exited between process enumeration and inspection.
            }
        }
        Start-Sleep -Milliseconds 500
    }
    exit $server.ExitCode
} finally {
    if (-not $server.HasExited) { $server.Kill() }
}
