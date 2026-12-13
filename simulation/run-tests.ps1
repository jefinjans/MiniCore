$ErrorActionPreference = 'Stop'

$compiler = (Get-Command iverilog -CommandType Application -TotalCount 1).Source
$runtime = (Get-Command vvp -CommandType Application -TotalCount 1).Source
$testbenches = @(
    'alu',
    'register_file',
    'program_counter',
    'instruction_decoder',
    'control_unit',
    'instruction_memory',
    'data_memory',
    'cpu',
    'stack'
)

Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $rtl = @(Get-ChildItem -LiteralPath rtl -Filter '*.v' -File | Sort-Object Name | ForEach-Object FullName)
    & $compiler -g2005 -Wall -tnull -s cpu @rtl
    if ($LASTEXITCODE -ne 0) { throw 'CPU Verilog-2005 compilation failed' }
    Write-Output 'PASS CPU RTL compilation (Verilog-2005)'

    foreach ($suite in $testbenches) {
        $top = "${suite}_tb"
        $binary = "simulation/$top.vvp"
        & $compiler -g2012 -Wall -s $top -o $binary @rtl "testbench/$top.sv"
        if ($LASTEXITCODE -ne 0) { throw "$top compilation failed" }

        & $runtime $binary 2>&1 | Tee-Object -FilePath "simulation/$suite.log"
        if ($LASTEXITCODE -ne 0) { throw "$top simulation failed" }
    }

    Write-Output "PASS full suite: $($testbenches.Count) testbenches"
} finally {
    Pop-Location
}
