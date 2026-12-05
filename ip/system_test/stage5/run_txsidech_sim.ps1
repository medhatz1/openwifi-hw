# Run the TX -> side_ch simulation from the scripts gen_stage5_txsidech_sim.tcl generated, then compare.
# Usage (PowerShell): & .\run_txsidech_sim.ps1
$ErrorActionPreference = 'Stop'
$viv = 'D:\Xilin\2025.1\Vivado\bin'
$x   = 'C:\Users\20103\Documents\GRADUATION\openwifi-hw\ip\system_test\build\stage3\stage3.sim\sim_tx\behav\xsim'
$s5  = 'C:\Users\20103\Documents\GRADUATION\openwifi-hw\ip\system_test\stage5'
$env:PATH = "$viv;$env:PATH"
Set-Location $x

if ($env:SKIP_BUILD -ne '1') { cmd /c "`"$x\compile.bat`"" } ; if (Select-String -Path "$x\xvlog.log" -Pattern '^ERROR' -Quiet) { throw 'compile failed, see xvlog.log' }
if ($env:SKIP_BUILD -ne '1') { cmd /c "`"$x\elaborate.bat`"" } ; if ($LASTEXITCODE) { throw 'elaborate failed, see elaborate.log' }

foreach ($src in 1, 2) {
    Write-Host "### running side_ch source $src"
    cmd /c "xsim tb_stage5_txsidech_behav -key {Behavioral:sim_1:Functional:tb_stage5_txsidech} -tclbatch tb_stage5_txsidech.tcl --testplusarg `"SRC=$src`" -log simulate_src$src.log"
    Select-String -Path "$x\simulate_src$src.log" -Pattern '### ' | ForEach-Object { $_.Line }
    Copy-Item "$s5\sim\sidech.txt" "$s5\sim\sidech_src$src.txt" -Force
    foreach ($r in 'ref_tx_valid', 'ref_tx_xfer', 'ref_txintf') {
        Copy-Item "$s5\sim\$r.txt" "$s5\sim\${r}_src$src.txt" -Force
    }
}
# the python on PATH is the broken gtkwave one
& "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe" "$s5\compare_txsidech.py" "$s5\sim"
