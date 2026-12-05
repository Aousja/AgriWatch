param(
    [ValidateSet('debug', 'release', 'web')][string]$Target = 'debug',
    [string]$DefinesFile = '.local/flutter-defines.json'
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if (!(Test-Path -LiteralPath $DefinesFile)) { throw 'Missing local build configuration. Supply -DefinesFile; do not commit credentials.' }
$config = Get-Content -LiteralPath $DefinesFile -Raw | ConvertFrom-Json
$url = [Uri]$config.SUPABASE_URL
$key = $config.SUPABASE_PUBLISHABLE_KEY
if (!$key) { $key = $config.SUPABASE_ANON_KEY }
if (!$url.IsAbsoluteUri -or $url.Scheme -ne 'https' -or !$key) { throw 'SUPABASE_URL and a client publishable/anon key are required.' }
if ($key.StartsWith('sb_secret_')) { throw 'Privileged keys must never be embedded in an application.' }
if ($key.StartsWith('eyJ')) {
    $encoded = $key.Split('.')[1].Replace('-', '+').Replace('_', '/')
    $encoded = $encoded.PadRight($encoded.Length + ((4 - $encoded.Length % 4) % 4), '=')
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encoded)) | ConvertFrom-Json
    if ($claims.role -ne 'anon') { throw 'Only an anon JWT or publishable client key may be embedded.' }
}
Write-Output "Building $Target with backend $($url.Host); key hidden."
$defineArgument = '--dart-define-from-file=' + (Resolve-Path -LiteralPath $DefinesFile).Path
if ($Target -eq 'web') { & flutter build web --no-pub $defineArgument }
else { & flutter build apk "--$Target" --no-pub $defineArgument }
if ($LASTEXITCODE -ne 0) { throw "Flutter build failed: $LASTEXITCODE" }
