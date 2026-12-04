# CUBEFREE 3D — てごたえのあるステージさがし（$script:only で対象をしぼれる）
$stamp=Get-Date -Format 'HHmmss'
$script:port=9360 + (Get-Random -Minimum 0 -Maximum 50)
$script:ud="$env:TEMP\cf_gen_udata_$stamp"
$script:win="1000,600"
$html=Resolve-Path "cubefree-3d\index.html"
$script:url="file:///" + $html.Path.Replace('\','/') + "?g=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))
Pump 2400
Write-Host ("ready=" + (Eval 'String(!!window.__CUBEFREE_READY__)'))

# label, w, h, gz, minP, want
$targets=@(
  @('S4',  6, 6, 2, 4, 4),
  @('S5',  6, 6, 3, 5, 5),
  @('S6',  7, 6, 2, 5, 6),
  @('S7',  7, 6, 3, 6, 7),
  @('S8',  7, 7, 3, 7, 8),
  @('S9',  7, 7, 4, 8, 10),
  @('S10', 8, 6, 3, 8, 12),
  @('S11', 8, 7, 3, 9, 15),
  @('S12', 8, 7, 2, 10, 18)
)
$tries=100; if($script:triesMax){ $tries=[int]$script:triesMax }
$seedMax=4; if($script:seedsMax){ $seedMax=[int]$script:seedsMax }
foreach($t in $targets){
  if($script:only -and ($script:only -notcontains $t[0])){ continue }
  $best=$null
  foreach($seed in 1..$seedMax){
    $sw=[Diagnostics.Stopwatch]::StartNew()
    $r=Eval ("__CF.gen(" + (1000*$seed + (Get-Random -Minimum 1 -Maximum 999)) + "," + $tries + "," + $t[1] + "," + $t[2] + "," + $t[3] + "," + $t[4] + "," + $t[5] + ")")
    $sw.Stop()
    if($r -eq 'null' -or $r -eq '<timeout>'){ Write-Host ($t[0] + " seed" + $seed + " => " + $r + " (" + [int]$sw.Elapsed.TotalSeconds + "s)") ; continue }
    $o=$r | ConvertFrom-Json
    if(-not $best -or ($o.allUsed -eq $true -and ($best.allUsed -ne $true -or $o.par -gt $best.par)) -or ((-not $o.allUsed) -and (-not $best.allUsed) -and $o.par -gt $best.par)){ $best=$o }
    Write-Host ($t[0] + " seed" + $seed + " " + [int]$sw.Elapsed.TotalSeconds + "s par=" + $o.par + " used=" + $o.used + "/" + $o.np + " allUsed=" + $o.allUsed)
    if($best.allUsed -and $best.par -ge ($t[5] + 3)){ break }
  }
  if($best){
    $ps=($best.p | ForEach-Object { "[" + $_[0] + "," + $_[1] + ",'" + $_[2] + "'," + $_[3] + "]" }) -join ','
    Write-Host ("PICK " + $t[0] + " par=" + $best.par + " ::  w:" + $best.w + ",h:" + $best.h + ", gold:[0," + $best.gz + ",2], p:[" + $ps + "]")
  } else { Write-Host ("PICK " + $t[0] + " :: none") }
}
Report-Errors
Close-Browser
Write-Host 'GEN DONE'
