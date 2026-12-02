# Gera o APK de release apontando para a API e guarda uma cópia de segurança
# do APK e do banco na pasta entrega/ (fora do git).
#
# Uso (na raiz do projeto):
#   .\scripts\gerar-apk.ps1 -ApiUrl https://academia-api.onrender.com   # API publicada
#   .\scripts\gerar-apk.ps1 -ApiUrl http://192.168.0.7:8000             # demo na rede local

param(
    [Parameter(Mandatory = $true)]
    [string]$ApiUrl
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$frontend = Join-Path $raiz "frontend"
$ApiUrl = $ApiUrl.TrimEnd("/")

if ($ApiUrl -notmatch "^https?://") {
    Write-Host "A URL precisa começar com http:// ou https://" -ForegroundColor Red
    exit 1
}
if ($ApiUrl -match "^http://(localhost|127\.0\.0\.1)") {
    Write-Host "localhost no celular é o próprio celular. Use o IP do computador." -ForegroundColor Red
    exit 1
}

Push-Location $frontend
try {
    # O Gradle escreve avisos na saída de erro; no PowerShell 5.1 com "Stop"
    # isso derrubaria o script. O que vale é o código de saída.
    $ErrorActionPreference = "Continue"
    flutter build apk --release "--dart-define=API_URL=$ApiUrl"
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    if ($codigo -ne 0) { throw "O build do APK falhou (código $codigo)." }
}
finally {
    Pop-Location
}

$data = Get-Date -Format "yyyy-MM-dd_HHmm"
$destino = Join-Path $raiz "entrega\$data"
New-Item -ItemType Directory -Force $destino | Out-Null

$tipo = if ($ApiUrl.StartsWith("https://")) { "online" } else { "rede-local" }
Copy-Item (Join-Path $frontend "build\app\outputs\flutter-apk\app-release.apk") `
    (Join-Path $destino "academia-app-$tipo.apk")
# As contas de demonstração só existem no modo rede local: em produção o
# seed.py não roda e o colaborador vem das variáveis de ambiente do Render.
$contas = if ($tipo -eq "online") {
    @(
        "Conta: o colaborador definido nas variáveis de ambiente do Render (e-mail e senha não ficam anotados aqui). Alunos podem se cadastrar pelo próprio app.",
        "As contas de demonstração (senha123) não existem na API publicada; valem só no modo rede local."
    )
} else {
    @("Contas: carla@academia.com (colaborador), ana@academia.com (aluno). Senha: senha123")
}
Set-Content -Path (Join-Path $destino "LEIA-ME.txt") -Encoding utf8 -Value (@(
    "APK gerado em $data",
    "API: $ApiUrl"
) + $contas)

$banco = Join-Path $raiz "backend\academia.db"
if (Test-Path $banco) { Copy-Item $banco (Join-Path $destino "academia.db") }

Write-Host ""
Write-Host "Pronto: $destino" -ForegroundColor Green
Write-Host "Copie o .apk para o celular e instale (permita 'fontes desconhecidas')."
