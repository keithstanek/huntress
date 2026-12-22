# Starts Postgres, Redis and the app from the portable toolchain in .toolchain.
# Usage: .\start.ps1        then open http://localhost:3100
# Ctrl+C stops the app; .\start.ps1 -Stop also stops Postgres and Redis.
param([switch]$Stop, [int]$Port = 3100)
$root = $PSScriptRoot
$tools = "$root\.toolchain"
$bin = "$tools\msys64\ucrt64\bin"
$redis = (Get-ChildItem "$tools\redis" -Directory | Select-Object -First 1).FullName
$env:PATH = "$bin;$env:PATH"

if ($Stop) {
  & "$redis\redis-cli.exe" -p 6380 shutdown nosave
  & "$bin\pg_ctl.exe" -D "$tools\pgdata" stop -m fast
  exit
}

$env:DATABASE_URL = "postgres://casebook@127.0.0.1:5433"
$env:REDIS_URL = "redis://127.0.0.1:6380/0"
$env:EMBED_SIDEKIQ = "true"

& "$bin\pg_isready.exe" -q -h 127.0.0.1 -p 5433
if ($LASTEXITCODE -ne 0) {
  Start-Process "$bin\pg_ctl.exe" -WindowStyle Hidden -ArgumentList "-D `"$tools\pgdata`" -o `"-p 5433 -c listen_addresses=127.0.0.1`" -l `"$tools\pg.log`" start"
}
if (-not (Get-NetTCPConnection -LocalPort 6380 -State Listen -ErrorAction SilentlyContinue)) {
  Start-Process "$redis\redis-server.exe" -WindowStyle Hidden -WorkingDirectory $redis -ArgumentList '--bind 127.0.0.1 --port 6380 --save ""'
}

# -Wait would also wait for Postgres itself, so poll instead.
foreach ($i in 1..30) {
  & "$bin\pg_isready.exe" -q -h 127.0.0.1 -p 5433
  if ($LASTEXITCODE -eq 0) { break }
  Start-Sleep -Milliseconds 500
}

Set-Location $root
ruby bin/rails db:prepare tailwindcss:build
ruby bin/rails server -p $Port
