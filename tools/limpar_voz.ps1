# Limpa as gravações de voz (narração e falas da abertura) e salva prontas pro jogo.
#
#   1. Grave cada fala num arquivo com o nome da chave da legenda (veja Tema.QUEM_FALA em scripts/tema.gd),
#      por exemplo quarto_1.wav, quarto_2b.m4a, e ponha em audio/voz_bruta/
#   2. Rode:  powershell -ExecutionPolicy Bypass -File tools\limpar_voz.ps1
#   3. Sai em audio/voz/<chave>.ogg; a abertura toca sozinha quando a legenda daquela chave aparece.
#
# O que o filtro faz, nesta ordem:
#   highpass 80 Hz      tira ronco de ventilador, pancada na mesa e o "grave" do vento no microfone
#   afftdn              redução de ruído de fundo (chiado constante)
#   equalizer 250 Hz -3 tira o som "abafado de caixa" (quarto pequeno)
#   equalizer 3,5 kHz +3  deixa a voz mais clara (presença)
#   deesser             suaviza os "s" chiados
#   acompressor         nivela partes baixas e altas da fala
#   loudnorm            volume final padrão (-16 LUFS), igual em todas as falas
#   silenceremove       corta o silêncio do começo e do fim
param(
    [string]$Entrada = "$PSScriptRoot\..\audio\voz_bruta",
    [string]$Saida = "$PSScriptRoot\..\audio\voz",
    [int]$Ruido = 25  # força da redução de ruído (dB); suba pra 30-35 se ainda chiar, desça se a voz ficar "robótica"
)

$ffmpeg = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (-not $ffmpeg) {
    $ffmpeg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $ffmpeg) { Write-Error "ffmpeg não encontrado. Instale com: winget install Gyan.FFmpeg"; exit 1 }

New-Item -ItemType Directory -Force $Saida | Out-Null
$filtro = "highpass=f=80,afftdn=nr=${Ruido}:nf=-40,equalizer=f=250:t=q:w=1:g=-3,equalizer=f=3500:t=q:w=1:g=3," +
    "deesser,acompressor=threshold=-20dB:ratio=3:attack=10:release=150:makeup=2," +
    "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse," +
    "loudnorm=I=-16:TP=-1.5:LRA=11"
$arquivos = Get-ChildItem $Entrada -File | Where-Object { $_.Extension -match '^\.(wav|mp3|m4a|ogg|flac|aac|webm)$' }
if (-not $arquivos) { Write-Host "Nenhuma gravação em $Entrada"; exit 0 }
foreach ($a in $arquivos) {
    $destino = Join-Path $Saida ($a.BaseName + ".ogg")
    & $ffmpeg -y -loglevel error -i $a.FullName -af $filtro -ac 1 -ar 44100 -c:a libvorbis -q:a 5 $destino
    if ($LASTEXITCODE -eq 0) { Write-Host "ok  $($a.Name) -> $destino" } else { Write-Host "ERRO em $($a.Name)" }
}
