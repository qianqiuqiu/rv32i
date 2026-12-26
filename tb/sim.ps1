param([switch]$Wave)
$ErrorActionPreference = "Stop"
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $sources = Get-ChildItem -Path "rtl/*.v", "tb/*.v" | Select-Object -ExpandProperty FullName
    iverilog -g2012 -Irtl -s tb_riscv_core -o core.vvp $sources
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($Wave) { vvp core.vvp +wave } else { vvp core.vvp }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}
