# CUBEFREE 3D — ステージ検証（重なり・解ける・パー）
$stamp=Get-Date -Format 'HHmmss'
$script:port=9300 + (Get-Random -Minimum 0 -Maximum 60)
$script:ud="$env:TEMP\cf_cdp_udata_$stamp"
$script:win="1100,650"
$html=Resolve-Path "cubefree-3d\index.html"
$script:url="file:///" + $html.Path.Replace('\','/') + "?v=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))

Pump 2500
Write-Host ("ready=" + (Eval 'String(!!window.__CUBEFREE_READY__)') + " fatalHidden=" + (Eval 'String(document.getElementById("fatal").hidden)'))
Write-Host ("title=" + (Eval 'JSON.stringify(__CF.stats())'))
Write-Host ("validate=" + (Eval '__CF.validate()'))
$all = Eval '__CF.solveAll()'
$items = $all | ConvertFrom-Json
$bad=0
foreach($it in $items){
  if(-not $it.ok -or $it.bad){ $bad++ }
  Write-Host ("lv" + $it.lv + " ok=" + $it.ok + " par=" + $it.moves + " pieces=" + $it.pieces + " cells=" + $it.cells + " size=" + $it.w + "x" + $it.h + " badOverlap=" + $it.bad + $(if($it.bad){'  <== OVERLAP'}elseif(-not $it.ok){'  <== UNSOLVABLE'}else{''}))
}
Write-Host ("BAD LEVELS = " + $bad)
Write-Host ("maps=" + (Eval 'JSON.stringify(__CF.LEVELS.map((L,i)=>__CF.mapText(i+1)))'))
Report-Errors
Close-Browser
Write-Host 'DONE'
