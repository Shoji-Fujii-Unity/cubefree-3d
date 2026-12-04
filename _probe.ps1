$stamp=Get-Date -Format 'HHmmss'
$script:port=9500 + (Get-Random -Minimum 0 -Maximum 50)
$script:ud="$env:TEMP\cf_probe_udata_$stamp"
$script:win="1180,660"
$html=Resolve-Path "cubefree-3d\index.html"
$script:url="file:///" + $html.Path.Replace('\','/') + "?p=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))
Pump 2600
Write-Host ("onScreens=" + (Eval 'JSON.stringify(Array.prototype.map.call(document.querySelectorAll(".screen.on"),function(s){return s.id}))'))
Write-Host ("helpClass=" + (Eval 'document.getElementById("sc-help").className'))
Write-Host ("helpPE=" + (Eval 'getComputedStyle(document.getElementById("sc-help")).display + " / " + getComputedStyle(document.getElementById("sc-help")).pointerEvents + " / vis=" + getComputedStyle(document.getElementById("sc-help")).visibility'))
Write-Host ("bodyClass=" + (Eval 'document.body.className'))
Write-Host ("startRect=" + (Eval 'JSON.stringify(document.getElementById("btn-start").getBoundingClientRect())'))
Write-Host ("elemAtStart=" + (Eval '(function(){var r=document.getElementById("btn-start").getBoundingClientRect();var e=document.elementFromPoint(r.x+r.width/2,r.y+r.height/2);return e? (e.id||e.tagName+"."+e.className) : "none"})()'))
Write-Host ("stats=" + (Eval '__CF.stats()'))
Write-Host ("firstActErr=" + (Eval '__CF.firstAct()'))
Write-Host ("lvlIdx=" + (Eval 'String(__CF.G.idx)') + " demo=" + (Eval 'String(__CF.G.demo)'))
Write-Host ("saved=" + (Eval '__CF.saved()'))
Report-Errors
Close-Browser
Write-Host 'PROBE DONE'
