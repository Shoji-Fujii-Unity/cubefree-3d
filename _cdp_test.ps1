# CUBEFREE 3D — ブラウズスモークテスト
# のこった headless edge をそうじ（--user-data-dir が自分のものだけ）
try{
  Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'headless' -and $_.CommandLine -match 'cf_(cdp|test|gen|probe|shot|levels)_udata' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}catch{}
Start-Sleep -Milliseconds 600
$stamp=Get-Date -Format 'HHmmss'
$script:port=9420 + (Get-Random -Minimum 0 -Maximum 60)
$script:ud="$env:TEMP\cf_test_udata_$stamp"
$script:win="1180,660"
$html=Resolve-Path "cubefree-3d\index.html"
$script:url="file:///" + $html.Path.Replace('\','/') + "?t=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))
$fails=0
function Chk($name,$cond,$info){
  if($cond){ Write-Host ("PASS  " + $name + $(if($info){"   [" + $info + "]"}else{''})) }
  else { $script:fails++; Write-Host ("FAIL  " + $name + "   [" + $info + "]") }
}
function St(){ return ((Eval '__CF.stats()') | ConvertFrom-Json) }
function Key($k){
  Send-Msg 'Input.dispatchKeyEvent' ([ordered]@{type='keyDown';key=$k;windowsVirtualKeyCode=0}) | Out-Null
  Send-Msg 'Input.dispatchKeyEvent' ([ordered]@{type='keyUp';key=$k;windowsVirtualKeyCode=0}) | Out-Null
  Pump 260
}
function DragTo($x,$y,$dx,$dy){
  Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseMoved';x=[double]$x;y=[double]$y;button='none'}) | Out-Null; Pump 70
  Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mousePressed';x=[double]$x;y=[double]$y;button='left';buttons=1;clickCount=1}) | Out-Null; Pump 80
  Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseMoved';x=[double]($x+$dx*0.5);y=[double]($y+$dy*0.5);button='left';buttons=1}) | Out-Null; Pump 70
  Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseMoved';x=[double]($x+$dx);y=[double]($y+$dy);button='left';buttons=1}) | Out-Null; Pump 130
  Send-Msg 'Input.dispatchMouseEvent' ([ordered]@{type='mouseReleased';x=[double]($x+$dx);y=[double]($y+$dy);button='left';buttons=0;clickCount=1}) | Out-Null; Pump 420
}

Pump 2600
Chk 'ready' ((Eval 'String(!!window.__CUBEFREE_READY__)') -eq 'true') ''
Chk 'no fatal' ((Eval 'String(document.getElementById("fatal").hidden)') -eq 'true') ''
$tj=Eval 'JSON.stringify(document.getElementById("sc-title").getBoundingClientRect())' | ConvertFrom-Json
Chk 'title centered' ($tj.top -gt 10 -and $tj.bottom -lt 660 -and $tj.left -gt 0) ("top=" + $tj.top + " bottom=" + $tj.bottom)
Chk 'canvas sized' ((Eval 'String(document.getElementById("scene").width>800)') -eq 'true') ''
$s0=St
Chk 'attract demo' ($s0.demo -eq $true) ("screens=" + $s0.screens)
Shot 't01_title'

# --- スタート
Click-El '#btn-start'; Pump 900
$s=St
Chk 'running after START' ($s.running -eq $true -and $s.demo -eq $false) ("level=" + $s.level + " pieces=" + $s.pieces)
Chk 'HUD moves 0' ((Eval 'document.getElementById("s-moves").textContent') -eq '0') ''
Chk 'HUD par shown' ((Eval 'document.getElementById("s-par").textContent') -match '^\d+$') ('par=' + (Eval 'document.getElementById("s-par").textContent'))
$act=Eval '__CF.firstAct()' | ConvertFrom-Json
Chk 'solver has plan' ($act.moves -gt 0) ('par=' + $act.moves + ' first=p' + $act.piece + ' d' + $act.dx + ',' + $act.dz + ' x' + $act.dist)

# --- すべかし（API）と もどす
$ok=Eval ("__CF.slide(" + $act.piece + "," + $act.dx + "," + $act.dz + "," + $act.dist + ")")
Pump 420
Chk 'slide by api' ($ok -eq 'true' -and (St).moves -eq 1) ("ok=" + $ok + " moves=" + (St).moves)
Chk 'undo works' ((Eval '__CF.undo()') -eq 'true' -and (St).moves -eq 0) ('moves=' + (St).moves)
Chk 'blocked move refused' ((Eval "__CF.slide(0,0,1,1)") -eq 'false' -or (St).moves -eq 0) ('goldIsH=' + (Eval "String(__CF.G.L.pieces[0].dir==='H')"))

# --- ドラッグで すべかし（ブロック本体をつかんで軸方向へ）
Eval '__CF.reset()' | Out-Null; Pump 350
$p1=Eval ("__CF.piecePoint(" + $act.piece + ")") | ConvertFrom-Json
$p2=Eval ("__CF.axisPoint(" + $act.piece + "," + $act.dx + "," + $act.dz + "," + $act.dist + ")") | ConvertFrom-Json
DragTo $p1.x $p1.y (($p2.x-$p1.x)*1.4) (($p2.y-$p1.y)*1.4)
Chk 'drag slides piece' ((St).moves -ge 1) ("moves=" + (St).moves + " delta=" + [math]::Round($p2.x-$p1.x) + "," + [math]::Round($p2.y-$p1.y))
Shot 't02_drag'

# --- レーンをタップして すべかし（しりのマスが いく マスを おす）
Eval '__CF.reset()' | Out-Null; Pump 350
Eval ("__CF.select(" + $act.piece + ")") | Out-Null; Pump 150
$pi=Eval ("__CF.pieceInfo(" + $act.piece + ")") | ConvertFrom-Json
$tx=[int]$pi.x + [int]$act.dx*(([int]$pi.len-1)+[int]$act.dist)
$tz=[int]$pi.z + [int]$act.dz*(([int]$pi.len-1)+[int]$act.dist)
$tp=Eval ("__CF.project(" + $tx + "," + $tz + ")") | ConvertFrom-Json
Eval ("__CF.tapAt(" + [int]$tp.x + "," + [int]$tp.y + ")") | Out-Null; Pump 450
Chk 'tap lane slides' ((St).moves -ge 1) ('moves=' + (St).moves + ' tapCell=' + $tx + ',' + $tz)

# --- キーボード（4方向おして 1回でもうごけば OK）
Eval '__CF.reset()' | Out-Null; Pump 300
Eval ("__CF.select(" + $act.piece + ")") | Out-Null
foreach($k in @('ArrowRight','ArrowLeft','ArrowUp','ArrowDown')){ Key $k; if((St).moves -ge 1){ break } }
Chk 'arrow key slides' ((St).moves -ge 1) ('moves=' + (St).moves)

# --- D パッド
Eval '__CF.reset()' | Out-Null; Pump 300
Eval ("__CF.select(" + $act.piece + ")") | Out-Null
foreach($kk in @('#k-right','#k-left','#k-up','#k-down')){ Click-El $kk; if((St).moves -ge 1){ break } }
Chk 'd-pad slides' ((St).moves -ge 1) ('moves=' + (St).moves)

# --- ブロックとりかえ（Tab）
$sel0=(St).sel
Eval '__CF.cycle()' | Out-Null
Chk 'cycle selection' ((St).sel -ne $sel0) ('sel ' + $sel0 + ' -> ' + (St).sel)

# --- ヒント
$h=Eval '__CF.hint(true)'
Pump 800
$hl=Eval 'document.getElementById("hintline").textContent'
Chk 'hint works' ($h -like 'OK*' -and $hl.Length -gt 0) ("hint=" + $h + " line=" + $hl)
Chk 'hint counted' (((Eval '__CF.saved()') | ConvertFrom-Json).hints -ge 1) (Eval '__CF.saved()')
Shot 't03_hint'

# --- ソルバーで AUTOPLAY → クリア画面
Eval '__CF.reset()' | Out-Null; Pump 300
$b=Eval '__CF.bot(true)'
Chk 'bot started' ($b -eq 'STARTED') $b
$seen=''; $st=$null
for($i=0;$i -lt 60;$i++){ Pump 900; $st=St; $seen=$st.screens; if($seen -match 'sc-clear'){ break } }
Chk 'clear screen' ($seen -match 'sc-clear') ("screens=" + $seen + " moves=" + $st.moves + " won=" + $st.won)
$stars=Eval 'document.getElementById("clear-stars").textContent'
Chk 'stars shown' ($stars -match [char]0x2605) ($stars + ' / ' + (Eval 'document.getElementById("clear-stats").textContent'))
Shot 't04_clear'
$sv=Eval '__CF.saved()' | ConvertFrom-Json
Chk 'save unlocked 2' ($sv.unlocked -ge 2) (Eval '__CF.saved()')

# --- つぎのステージ（自動再生がのこっていないこと）
Click-El '#btn-next'; Pump 1200
$st=St
Chk 'next level running' ($st.level -eq 2 -and $st.running -eq $true -and $st.auto -eq $false) ("level=" + $st.level + " running=" + $st.running + " auto=" + $st.auto + " screens=" + $st.screens)

# --- 一時停止
Click-El '#btn-pause'; Pump 500
Chk 'pause screen' ((St).screens -match 'sc-pause') (St).screens
Chk 'pause stats' ((Eval 'document.getElementById("pause-stats").textContent').Length -gt 4) (Eval 'document.getElementById("pause-stats").textContent')
Shot 't05_pause'
Click-El '#btn-home'; Pump 700
Chk 'back to title' ((St).screens -match 'sc-title') (St).screens

# --- ステージえらび
Click-El '#btn-select'; Pump 500
$lvCount=Eval 'document.querySelectorAll("#lv-grid .lv").length'
$locked=Eval 'document.querySelectorAll("#lv-grid .lock").length'
$done=Eval 'document.querySelectorAll("#lv-grid .done").length'
Chk 'select grid' ([int]$lvCount -eq 12 -and [int]$locked -ge 10 -and [int]$done -ge 1) ("cards=" + $lvCount + " locked=" + $locked + " done=" + $done)
Shot 't06_select'
Click-El '#btn-sel-back'; Pump 400

# --- あそびかた
Click-El '#btn-help'; Pump 500
$hr=Eval 'JSON.stringify(document.getElementById("sc-help").getBoundingClientRect())' | ConvertFrom-Json
$rules=Eval 'document.getElementById("rules").textContent'
Chk 'help readable' ($hr.top -gt 0 -and $hr.bottom -lt 700 -and $rules.Length -gt 60) ("top=" + $hr.top + " bottom=" + $hr.bottom + " rules=" + $rules.Length)
Shot 't07_help'
Click-El '#btn-help-ok'; Pump 400

# --- ことば
Chk 'lang en' ((Eval '(__CF.langSet("en"), document.querySelector("#btn-start").textContent)') -match 'START|Play|BEGIN|PLAY') (Eval 'document.querySelector("#btn-start").textContent')
Chk 'lang zh' ((Eval '(__CF.langSet("zh"), document.querySelector("#btn-start").textContent)') -match '开始|開始|游玩|游戏') (Eval 'document.querySelector("#btn-start").textContent')
Shot 't08_lang'
Chk 'lang ja' ((Eval '(__CF.langSet("ja"), document.querySelector("#btn-start").textContent)') -match 'はじめる') (Eval 'document.querySelector("#btn-start").textContent')

# --- サウンド ON/OFF（タイトルが落ち着いてから押す）
Pump 600
Click-El '#seg-sound button[data-s="0"]'; Pump 400
Chk 'sound off' ((((Eval '__CF.saved()')|ConvertFrom-Json).sound) -eq $false) (Eval '__CF.saved()')
Click-El '#seg-sound button[data-s="1"]'; Pump 400
Chk 'sound on' ((((Eval '__CF.saved()')|ConvertFrom-Json).sound) -eq $true) ''

# --- 手机サイズ / 縦向き
Set-Viewport 844 390 $true; Pump 1000
Chk 'landscape ok on phone' ((St).screens -notmatch 'sc-rotate') (St).screens
Click-El '#btn-start'; Pump 900
$fit=Eval 'JSON.stringify(document.getElementById("pads").getBoundingClientRect())' | ConvertFrom-Json
Chk 'pads inside phone' ($fit.bottom -le 391 -and $fit.right -le 845) ("bottom=" + $fit.bottom + " right=" + $fit.right)
Shot 't09_phone'
Set-Viewport 390 844 $true; Pump 1000
Chk 'rotate hint' ((St).screens -match 'sc-rotate') (St).screens
Shot 't10_portrait'
Click-El '#btn-rot-ok'; Pump 400
Set-Viewport 1180 660 $false; Pump 800
Chk 'rotate dismissed' ((St).screens -notmatch 'sc-rotate') (St).screens

# --- 再読み込み
Send-Msg 'Page.reload' ([ordered]@{}) | Out-Null; Pump 3400
Chk 'ready after reload' ((Eval 'String(!!window.__CUBEFREE_READY__)') -eq 'true') ''
$sv2=Eval '__CF.saved()'
Chk 'save persisted' ($sv2 -match '"unlocked":2') $sv2
Shot 't11_reload'

Write-Host '--- 12ステージ 検証 ---'
Write-Host ('solveAll=' + (Eval '__CF.solveAll()'))
Write-Host ('validate=' + (Eval '__CF.validate()'))
Write-Host ('pars=' + (Eval 'JSON.stringify(__CF.PAR)'))
Report-Errors
Close-Browser
Write-Host ('FAILS = ' + $fails)
Write-Host 'SMOKE DONE'
