<#
.SYNOPSIS
    Compila y ejecuta el receptor C# desde Windows.

.DESCRIPTION
    Se puede lanzar desde una terminal de Windows o desde WSL mediante
    run-from-wsl.sh. Los argumentos se pasan tal cual al receptor:

        .\run-on-windows.ps1 --check
        .\run-on-windows.ps1 --list-devices
        .\run-on-windows.ps1 --play --text "hola"
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $AppArgs
)

$ErrorActionPreference = 'Stop'
$project = Join-Path $PSScriptRoot 'Receptor.csproj'

dotnet build $project -c Release --nologo
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

dotnet run --project $project -c Release --no-build -- @AppArgs
exit $LASTEXITCODE
