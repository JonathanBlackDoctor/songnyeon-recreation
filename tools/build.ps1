# Builds index.html (single file, works offline) from src/index.template.html + assets/.
#   tools\build.ps1          -> index.html
#   tools\build.ps1 -Ref     -> index.ref.html, with the mockup photos as an overlay (press ` to cycle) for checking positions
param([switch]$Ref)
$ErrorActionPreference = 'Stop'
$web = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object System.Text.UTF8Encoding($false)
$html = [IO.File]::ReadAllText((Join-Path $web 'src\index.template.html'), $utf8)
$b64 = { param($p) [Convert]::ToBase64String([IO.File]::ReadAllBytes($p)) }
$html = [regex]::Replace($html, '\{\{b64:([^}]+)\}\}', { param($m) & $b64 (Join-Path $web $m.Groups[1].Value) })
$html = [regex]::Replace($html, '\{\{b64\?:([^}]+)\}\}', { param($m) $p = Join-Path $web $m.Groups[1].Value; if (Test-Path -LiteralPath $p) { & $b64 $p } else { '' } })
$out = 'index.html'
if ($Ref) {
  $a0 = (Get-ChildItem (Split-Path $web -Parent) -Recurse -Filter 'A0.png' | Select-Object -First 1).FullName
  $a1 = Join-Path (Split-Path $a0 -Parent) 'A1.png'
  $imgs = '<img class="ref" id="refA0" alt="" src="data:image/png;base64,' + (& $b64 $a0) + '"><img class="ref" id="refA1" alt="" src="data:image/png;base64,' + (& $b64 $a1) + '">'
  $css = '.ref{position:fixed;z-index:90;left:50%;top:50%;width:calc(1672*var(--u));height:calc(941*var(--u));transform:translate(-50%,-50%);pointer-events:none;display:none}'
  $js = 'let refMode=0;function setRef(m){refMode=m;const id=document.body.classList.contains("cover")?"refA1":"refA0";document.querySelectorAll(".ref").forEach(e=>{e.style.display=m&&e.id===id?"block":"none";e.style.opacity=m===1?.5:1;e.style.mixBlendMode=m===3?"difference":"normal"})}document.addEventListener("keydown",e=>{if(e.key==="`")setRef((refMode+1)%4)});'
  $html = $html.Replace('<!--REF-->', $imgs).Replace('/*REFCSS*/', $css).Replace('/*REFJS*/', $js)
  $out = 'index.ref.html'
}
[IO.File]::WriteAllText((Join-Path $web $out), $html, $utf8)
'{0}  {1:N0} bytes' -f $out, (Get-Item (Join-Path $web $out)).Length
