# PowerShell build script for RV32I test program
param(
    [string]$Asm = "tb/test.asm",
    [string]$Linker = "tb/link.ld",
    [string]$OutDir = "build"
)

$ErrorActionPreference = "Stop"

if (!(Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

# Try to find the toolchain
$prefixes = @("riscv64-unknown-elf-", "riscv-none-elf-")
$gcc = $null
$objcopy = $null

# Search in PATH
foreach ($prefix in $prefixes) {
    if (Get-Command "${prefix}gcc" -ErrorAction SilentlyContinue) {
        $gcc = "${prefix}gcc"
        $objcopy = "${prefix}objcopy"
        break
    }
}

if (!$gcc) {
    Write-Host "Error: RISC-V GCC toolchain not found in PATH." -ForegroundColor Red
    Write-Host "Add riscv-none-elf-gcc or riscv64-unknown-elf-gcc and matching objcopy to PATH."
    exit 1
}

Write-Host "Using toolchain: $gcc" -ForegroundColor Green

$elf = Join-Path $OutDir "test.elf"
$bin = Join-Path $OutDir "test.bin"
$hex = Join-Path (Split-Path $Asm -Parent) "test.hex"

$riscvAsmFlags = @(
    "-march=rv32i",
    "-mabi=ilp32",
    "-c",
    "-x", "assembler"
)
$riscvLinkFlags = @(
    "-march=rv32i",
    "-mabi=ilp32",
    "-nostdlib",
    "-nostartfiles",
    "-Wl,--no-relax"
)

Write-Host "[1/4] Assembling $Asm" -ForegroundColor Cyan
$obj = Join-Path $OutDir "test.o"
& $gcc $riscvAsmFlags -o $obj $Asm
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[2/4] Linking -> $elf" -ForegroundColor Cyan
& $gcc $riscvLinkFlags -o $elf $obj -T $Linker
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[3/4] Objcopy ELF -> raw binary" -ForegroundColor Cyan
& $objcopy -O binary $elf $bin
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[4/4] Converting binary -> hex image" -ForegroundColor Cyan

[byte[]]$bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $bin).Path)
$wordCount = [Math]::Ceiling($bytes.Length / 4)
$lines = New-Object System.Collections.Generic.List[string]
for ($i=0; $i -lt $wordCount; $i++) {
    $idx = $i*4
    if ($idx -lt $bytes.Length)      { $b0 = $bytes[$idx] }      else { $b0 = 0 }
    if ($idx+1 -lt $bytes.Length)    { $b1 = $bytes[$idx+1] }    else { $b1 = 0 }
    if ($idx+2 -lt $bytes.Length)    { $b2 = $bytes[$idx+2] }    else { $b2 = 0 }
    if ($idx+3 -lt $bytes.Length)    { $b3 = $bytes[$idx+3] }    else { $b3 = 0 }
    $word = [int]$b0 -bor ([int]$b1 -shl 8) -bor ([int]$b2 -shl 16) -bor ([int]$b3 -shl 24)
    $lines.Add(($word.ToString("x8")))
}
Set-Content -Path $hex -Value $lines -Encoding ASCII

Write-Host "[4/4] Done. Hex written to $hex" -ForegroundColor Green

Write-Host "Preview first 10 lines:" -ForegroundColor DarkGray
Get-Content $hex | Select-Object -First 10 | ForEach-Object { Write-Host $_ }
