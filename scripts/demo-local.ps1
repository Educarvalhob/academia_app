# Plano B da apresentação: API rodando neste computador, acessível pelo
# celular na mesma rede Wi-Fi.
#
# Uso (na raiz do projeto):
#   .\scripts\demo-local.ps1            # porta 8000
#   .\scripts\demo-local.ps1 -Porta 9000

param([int]$Porta = 8000)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$backend = Join-Path $raiz "backend"
$python = Join-Path $backend "venv\Scripts\python.exe"

if (-not (Test-Path $python)) {
    Write-Host "Crie o venv antes: veja backend/README.md" -ForegroundColor Red
    exit 1
}

# IP da placa de rede que tem saída para a internet (a do Wi-Fi ou cabo).
$ip = (Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq "Up" } |
    Select-Object -First 1).IPv4Address.IPAddress

if (-not $ip) {
    Write-Host "Não achei um IP de rede. O computador está conectado ao Wi-Fi?" -ForegroundColor Red
    exit 1
}

$url = "http://${ip}:$Porta"
Write-Host ""
Write-Host "API para a demo: $url" -ForegroundColor Green
Write-Host "1. No celular (mesmo Wi-Fi), abra $url/docs no navegador para testar."
Write-Host "   Se não abrir, libere o Python no Firewall do Windows (rede privada)."
Write-Host "2. Gere o APK com:  .\scripts\gerar-apk.ps1 -ApiUrl $url"
Write-Host "3. Contas: carla@academia.com (colaborador) e ana@academia.com (aluno), senha senha123"
Write-Host ""
Write-Host "Ctrl+C para parar a API." -ForegroundColor DarkGray
Write-Host ""

Push-Location $backend
try {
    # O uvicorn escreve os logs na saída de erro; não é falha.
    $ErrorActionPreference = "Continue"
    & $python -m uvicorn app.main:app --host 0.0.0.0 --port $Porta
}
finally {
    Pop-Location
}
