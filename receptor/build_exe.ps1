# Genera dist\CellphoneSpeakerReceptor.exe con PyInstaller.
# Requiere PyInstaller: py -3.12 -m pip install pyinstaller

$ErrorActionPreference = "Stop"
$receptorDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Push-Location $receptorDir
try {
    py -3.12 -m PyInstaller --version *> $null
    if ($LASTEXITCODE -ne 0) {
        throw "No encontré PyInstaller. Instálalo con: py -3.12 -m pip install pyinstaller"
    }

    py -3.12 -m PyInstaller --clean --noconfirm receptor.spec
    if ($LASTEXITCODE -ne 0) {
        throw "PyInstaller falló al generar el ejecutable."
    }

    Write-Host "Listo: $(Join-Path $receptorDir 'dist\CellphoneSpeakerReceptor.exe')"
} finally {
    Pop-Location
}
