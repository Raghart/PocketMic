#!/usr/bin/env bash
#
# Compila el receptor en WSL y lo ejecuta con el .NET de Windows.
#
# WSL no puede abrir dispositivos de audio de Windows, así que la compilación
# se hace aquí y la ejecución se delega a dotnet.exe mediante interop.
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project="$script_dir/Receptor.csproj"
assembly="$script_dir/bin/Release/net8.0-windows/receptor.dll"

if ! command -v dotnet >/dev/null 2>&1; then
    echo "Error: no encontré el SDK de .NET en WSL." >&2
    exit 1
fi

if ! command -v dotnet.exe >/dev/null 2>&1; then
    echo "Error: no encontré dotnet.exe (interop con Windows)." >&2
    echo "Comprueba que .NET está instalado en Windows y que WSL tiene interop habilitado." >&2
    exit 1
fi

echo "Compilando receptor con .NET $(dotnet --version) en WSL..."
dotnet build "$project" -c Release --nologo

if [[ ! -f "$assembly" ]]; then
    echo "Error: no se generó $assembly." >&2
    exit 1
fi

assembly_win="$(wslpath -w "$assembly")"
exec dotnet.exe "$assembly_win" "$@"
