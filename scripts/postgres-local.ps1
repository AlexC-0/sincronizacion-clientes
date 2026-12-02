param(
    [ValidateSet('Start','Stop')][string]$Action = 'Start',
    [ValidateRange(1024,65535)][int]$Port = 55438
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$localRoot = Join-Path $repoRoot '.local'
$pgRoot = Join-Path $localRoot 'pgsql'
$dataRoot = Join-Path $localRoot 'pgdata'
$binRoot = Join-Path $pgRoot 'bin'
if ($Action -eq 'Stop') {
    & (Join-Path $binRoot 'pg_ctl.exe') -D $dataRoot -m fast -w stop
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo detener PostgreSQL' }
    exit
}
[System.IO.Directory]::CreateDirectory($localRoot) | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $binRoot 'postgres.exe'))) {
    $zipPath = Join-Path $localRoot 'postgresql-17.7.zip'
    & curl.exe --fail --silent --show-error --location 'https://get.enterprisedb.com/postgresql/postgresql-17.7-1-windows-x64-binaries.zip' --output $zipPath
    if ($LASTEXITCODE -ne 0) { throw 'Descarga fallida' }
    if ((Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash -ne '2AACC055D9BAC49763AC0164759C13866BC0235123D7FFDBB6A6AAA20DC25D9A') { throw 'Huella inesperada del archivo PostgreSQL' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName -match '^pgsql/(bin|lib|share)/' -and -not $entry.FullName.EndsWith('/')) {
                $target = [System.IO.Path]::GetFullPath((Join-Path $localRoot $entry.FullName))
                if (-not $target.StartsWith($pgRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'Ruta de archivo no permitida' }
                [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target)) | Out-Null
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $false)
            }
        }
    } finally { $archive.Dispose() }
}
if (-not (Test-Path -LiteralPath (Join-Path $dataRoot 'PG_VERSION'))) {
    $passwordFile = Join-Path $localRoot 'init-password.tmp'
    [System.IO.File]::WriteAllText($passwordFile, 'solo-desarrollo-local', [System.Text.UTF8Encoding]::new($false))
    try {
        & (Join-Path $binRoot 'initdb.exe') -D $dataRoot -U sincronizacion --encoding=UTF8 --locale=C --auth=scram-sha-256 --pwfile=$passwordFile
        if ($LASTEXITCODE -ne 0) { throw 'initdb fallo' }
    } finally { Remove-Item -LiteralPath $passwordFile -ErrorAction SilentlyContinue }
    Add-Content -LiteralPath (Join-Path $dataRoot 'postgresql.conf') -Value "`nlisten_addresses = '127.0.0.1'`nport = $Port"
}
& (Join-Path $binRoot 'pg_ctl.exe') -D $dataRoot status *> $null
if ($LASTEXITCODE -ne 0) {
    & (Join-Path $binRoot 'pg_ctl.exe') -D $dataRoot -l (Join-Path $localRoot 'postgres.log') -w start
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo arrancar PostgreSQL' }
}
$previousPassword = $env:PGPASSWORD
try {
    $env:PGPASSWORD = 'solo-desarrollo-local'
    $actualData = & (Join-Path $binRoot 'psql.exe') -h 127.0.0.1 -p $Port -U sincronizacion -d postgres -tAc 'SHOW data_directory'
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo identificar el cluster local' }
    $actualPath = [System.IO.Path]::GetFullPath(($actualData | Out-String).Trim()).Replace([System.IO.Path]::DirectorySeparatorChar, '/').TrimEnd('/')
    $expectedPath = [System.IO.Path]::GetFullPath($dataRoot).Replace([System.IO.Path]::DirectorySeparatorChar, '/').TrimEnd('/')
    if (-not $actualPath.Equals($expectedPath, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'El puerto pertenece a otro cluster; no se crean bases en ese destino' }
    foreach ($database in @('sincronizacion', 'sincronizacion_test')) {
        $exists = & (Join-Path $binRoot 'psql.exe') -h 127.0.0.1 -p $Port -U sincronizacion -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$database'"
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo comprobar la base' }
        if ($exists -ne '1') {
            & (Join-Path $binRoot 'createdb.exe') -h 127.0.0.1 -p $Port -U sincronizacion $database
            if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear la base' }
        }
    }
} finally { $env:PGPASSWORD = $previousPassword }
Write-Output "PostgreSQL local disponible en 127.0.0.1:$Port"
