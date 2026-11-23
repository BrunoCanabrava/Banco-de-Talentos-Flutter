# Sobe o build web nas portas 8080 (perfil comum) e 8081 (admin).
# Uso: .\serve-web.ps1  (depois de `flutter build web --release`)
$web = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'build\web'

if (-not (Test-Path $web)) {
  throw 'Rode "flutter build web --release" antes de servir o app.'
}

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.IPAddress -like '192.168.*' -or $_.IPAddress -like '10.*' } |
  Select-Object -First 1).IPAddress

if (-not $ip) { $ip = 'localhost' }

foreach ($port in 8080, 8081) {
  $ocupada = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
  if ($ocupada) {
    Write-Host "Porta $port ja em uso - nada foi iniciado nela."
  } else {
    Start-Process -FilePath python -ArgumentList @('-m', 'http.server', "$port", '--directory', $web) -WindowStyle Hidden
    Write-Host "Servidor iniciado: http://$ip`:$port"
  }
}

Write-Host ""
Write-Host "No celular, use a mesma rede Wi-Fi e abra:"
Write-Host "  http://$ip`:8080  (perfil comum)"
Write-Host "  http://$ip`:8081  (admin)"
