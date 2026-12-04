# CUBEFREE 3D — 画面キャプチャ
$stamp=Get-Date -Format 'HHmmss'
$script:port=9540 + (Get-Random -Minimum 0 -Maximum 50)
$script:ud="$env:TEMP\cf_shot_udata_$stamp"
$script:win="1280,720"
$html=Resolve-Path "cubefree-3d\index.html"
$script:url="file:///" + $html.Path.Replace('\','/') + "?s=" + $stamp
$script:outdir=Join-Path (Split-Path $html.Path) "shots"
Invoke-Expression ([IO.File]::ReadAllText((Join-Path (Split-Path $html.Path) "_cdp_lib.ps1")))
Pump 2600
Shot 's1_title'
Eval '__CF.langSet("ja")' | Out-Null; Pump 300
foreach($n in @(1,4,6,9,12)){
  Eval ("__CF.start(" + ($n-1) + ")") | Out-Null; Pump 900
  Eval '__CF.bot(false)' | Out-Null; Pump 400
  Shot ("s2_lv{0:d2}" -f $n)
}
# ヒント じょうほう（矢じりと幽霊マス）
Eval '__CF.start(8)' | Out-Null; Pump 800; Eval '__CF.bot(false)' | Out-Null
Eval '__CF.hint(false)' | Out-Null; Pump 500
Shot 's3_hint_ghost'
# クリア画面
Eval '__CF.start(4)' | Out-Null; Pump 700; Eval '__CF.bot(false)' | Out-Null
Eval '__CF.bot(true)' | Out-Null
$seen=''
for($i=0;$i -lt 40;$i++){ Pump 900; $seen=((Eval '__CF.stats()')|ConvertFrom-Json).screens; if($seen -match 'sc-clear'){ break } }
Shot 's4_clear'
# えらび画面 / あそびかた
Eval '__CF.title()' | Out-Null; Pump 800
Eval '__CF.selectScreen()' | Out-Null; Pump 500
Shot 's5_select'
# 手机
Set-Viewport 844 390 $true; Pump 1000
Eval '__CF.start(8)' | Out-Null; Pump 800; Eval '__CF.bot(false)' | Out-Null
Shot 's6_phone'
Eval '__CF.langSet("en")' | Out-Null; Pump 400
Shot 's7_phone_en'
Set-Viewport 390 844 $true; Pump 900
Shot 's8_portrait'
Set-Viewport 1280 720 $false; Pump 900
Eval '__CF.langSet("zh")' | Out-Null; Eval '__CF.start(11)' | Out-Null; Pump 800; Eval '__CF.bot(false)' | Out-Null
Shot 's9_desktop_zh'
Report-Errors
Close-Browser
Write-Host 'SHOTS DONE'
