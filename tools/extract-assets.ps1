# A안 시안 사진(작업파일/A안기준)에서 장식과 표지 글씨를 투명 PNG로 따낸다.
# 종이색을 빼고 그림만 남기므로 어떤 화면 비율에서도 네모난 자국 없이 얹을 수 있다.
param([string]$Only = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Keyer {
  public static string Key(string src, int x, int y, int w, int h, string dst, double t, int feather, string edges) {
    bool fl = edges.Contains("L"), ft = edges.Contains("T"), fr = edges.Contains("R"), fb = edges.Contains("B");
    using (var bmp0 = new Bitmap(src)) using (var bmp = bmp0.Clone(new Rectangle(x, y, w, h), PixelFormat.Format32bppArgb)) {
      var d = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
      int n = w * h * 4; byte[] px = new byte[n]; Marshal.Copy(d.Scan0, px, 0, n);
      double[] bg = new double[3];
      for (int c = 0; c < 3; c++) {
        int[] hist = new int[256]; for (int i = c; i < n; i += 4) hist[px[i]]++;
        int target = (int)(w * (double)h * 0.80), acc = 0;
        for (int v = 0; v < 256; v++) { acc += hist[v]; if (acc >= target) { bg[c] = v; break; } }
      }
      for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
        int o = (j * w + i) * 4; double a = 0;
        for (int c = 0; c < 3; c++) { double v = (bg[c] - px[o + c]) / bg[c]; if (v > a) a = v; }
        if (a > 1) a = 1; double a2 = a;
        if (a <= t) a2 = 0; else if (a < 2 * t) { double s = (a - t) / t; s = s * s * (3 - 2 * s); a2 = a * s; }
        if (a > 0.0001) for (int c = 0; c < 3; c++) {
          double v = bg[c] - (bg[c] - px[o + c]) / a; px[o + c] = (byte)Math.Max(0, Math.Min(255, Math.Round(v)));
        }
        double f = 1;
        if (feather > 0) {
          if (fl) f = Math.Min(f, (double)i / feather); if (fr) f = Math.Min(f, (double)(w - 1 - i) / feather);
          if (ft) f = Math.Min(f, (double)j / feather); if (fb) f = Math.Min(f, (double)(h - 1 - j) / feather);
        }
        byte al = (byte)Math.Round(255 * a2 * Math.Max(0, Math.Min(1, f)));
        if (al == 0) { px[o] = 0; px[o + 1] = 0; px[o + 2] = 0; }
        px[o + 3] = al;
      }
      Marshal.Copy(px, 0, d.Scan0, n); bmp.UnlockBits(d); bmp.Save(dst, ImageFormat.Png);
      return String.Format("paper rgb({0},{1},{2})", bg[2], bg[1], bg[0]);
    }
  }
}
'@

$web = Split-Path $PSScriptRoot -Parent
$out = Join-Path $web 'assets'
New-Item -ItemType Directory -Force $out | Out-Null
# A0.png (game screen) and A1.png (cover) live in a sibling folder of the web folder.
$A0 = (Get-ChildItem (Split-Path $web -Parent) -Recurse -Filter 'A0.png' | Select-Object -First 1).FullName
$A1 = Join-Path (Split-Path $A0 -Parent) 'A1.png'

# 이름, 원본, x, y, 너비, 높이, 문턱, 가장자리 흐림(px), 흐리게 할 변
$jobs = @(
  @('ribbon',       $A0, 1238,   0, 434, 372, 0.045, 14, 'LB'),
  @('sprig',        $A0,   28, 636, 190, 152, 0.045, 12, 'LTRB'),
  @('cover-top',    $A1,    0,   0, 1672, 330, 0.10, 10, 'B'),
  @('cover-bottom', $A1, 1200, 630, 472, 311, 0.10, 12, 'LT'),
  @('cover-title',  $A1,  400, 326, 872, 424, 0.10, 10, 'LTRB'),
  @('bow',          $A1,  292, 108, 1136, 218, 0.10, 10, 'LTRB')
)
foreach ($j in $jobs) {
  if ($Only -and $j[0] -ne $Only) { continue }
  $dst = Join-Path $out ($j[0] + '.png')
  $info = [Keyer]::Key($j[1], $j[2], $j[3], $j[4], $j[5], $dst, $j[6], $j[7], $j[8])
  '{0,-13} {1,7:N0} bytes  {2}' -f $j[0], (Get-Item $dst).Length, $info
}
