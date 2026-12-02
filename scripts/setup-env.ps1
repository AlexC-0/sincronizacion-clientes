param(
    [ValidateRange(1024,65535)][int]$DatabasePort = 55438,
    [ValidateRange(1024,65535)][int]$ApiPort = 3008
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$envPath = Join-Path $repoRoot '.env'
if (Test-Path -LiteralPath $envPath) { throw '.env ya existe; se conserva sin cambios' }
$bytes = New-Object byte[] 32
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
$token = [System.BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
$content = [System.IO.File]::ReadAllText((Join-Path $repoRoot '.env.example')).Replace('API_TOKEN=', 'API_TOKEN=' + $token)
$content = $content.Replace(':55438/', ':' + $DatabasePort + '/').Replace('PORT=3008', 'PORT=' + $ApiPort)
[System.IO.File]::WriteAllText($envPath, $content, [System.Text.UTF8Encoding]::new($false))
Write-Output '.env creado con token aleatorio; no se muestra su valor'
