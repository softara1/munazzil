param([string]$Exe,[string]$Pre,[string]$Out='capture')
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class WinApi { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); }'
New-Item -ItemType Directory -Force $Out | Out-Null
$ws = New-Object -ComObject WScript.Shell
$script:p = $null
function Hide-Term { Get-Process msedge,msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Get-Process WindowsTerminal,OpenConsole -ErrorAction SilentlyContinue | ForEach-Object { if ($_.MainWindowHandle -ne 0) { [WinApi]::ShowWindow($_.MainWindowHandle, 6) | Out-Null } } }
function KillApp { Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(sdm|munazzil|misterdownloadmanager|mdm|yt-dlp|ffmpeg)' -and $_.ProcessName -ne 'ffmpegrec' } | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2 }
function Snap($n){ Hide-Term; try { if ($script:p -and -not $script:p.HasExited) { $ws.AppActivate($script:p.Id) | Out-Null } } catch {}; Start-Sleep -Milliseconds 500; $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $im=New-Object System.Drawing.Bitmap($b.Width,$b.Height); $g=[System.Drawing.Graphics]::FromImage($im); $g.CopyFromScreen(0,0,0,0,$im.Size); $im.Save("$Out/$Pre-$n.png"); $g.Dispose(); $im.Dispose() }
function Start-App { $script:p = Start-Process -FilePath $Exe -PassThru; Start-Sleep -Seconds 8; Hide-Term; $ws.AppActivate($script:p.Id) | Out-Null; Start-Sleep -Seconds 1 }
function Ensure-App { if ($script:p.HasExited) { Start-App; $ws.SendKeys('{ESC}'); Start-Sleep -Seconds 1 } }
$data = Join-Path $env:RUNNER_TEMP "data-$Pre"
Remove-Item $data -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $data | Out-Null
$env:MDM_DATA_DIR = $data
KillApp
$lang = if ($Pre -like '*ar') { 'ar' } else { 'en' }
$mn = if ($lang -eq 'ar') { @{video='ف';opt='خ'} } else { @{video='v';opt='o'} }
$key = if ($lang -eq 'ar') { @{t='ا';f='م';d='ل';v='ع';h='ت'} } else { @{t='t';f='f';d='d';v='v';h='h'} }
function AltMenu($k) { if ($k -eq $key['t']) { $ws.SendKeys("%$($key['f'])"); Start-Sleep -Milliseconds 600; $ws.SendKeys($(if ($lang -eq 'ar') { '{RIGHT}' } else { '{LEFT}' })) } else { $ws.SendKeys("%$k") } }
if ($lang -eq 'ar') {
  Start-App; Stop-Process -Id $script:p.Id -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 3
  foreach ($f in Get-ChildItem $data -Recurse -File -Filter *.json) { $t = Get-Content $f.FullName -Raw
    if ($t -match '"language_asked"') { $j = $t | ConvertFrom-Json
      $j.settings | Add-Member -NotePropertyName language -NotePropertyValue 'ar' -Force
      $j.settings | Add-Member -NotePropertyName language_asked -NotePropertyValue $true -Force
      $j | ConvertTo-Json -Depth 50 | Set-Content $f.FullName -Encoding UTF8 } }
}

Start-App
$ws.SendKeys('{ESC}'); Start-Sleep -Seconds 3; $ws.SendKeys('{ESC}'); Start-Sleep -Seconds 3; $ws.SendKeys('{ESC}'); Start-Sleep -Seconds 2; Ensure-App
Snap 'wm-01-empty-list'
# three real downloads of small files
$urls = 'https://raw.githubusercontent.com/softara1/munazzil/main/LICENSE','https://raw.githubusercontent.com/softara1/munazzil/main/go.sum','https://raw.githubusercontent.com/softara1/munazzil/main/README.md'
foreach ($u in $urls) {
  Ensure-App
  Set-Clipboard -Value $u
  AltMenu $key['t']; Start-Sleep -Seconds 1; $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 2
  $ws.SendKeys('^a'); $ws.SendKeys('^v'); Start-Sleep -Seconds 1; $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 4
  Snap 'wm-02-add-step'
  $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 4
  $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 3
  $ws.SendKeys('{ESC}'); Start-Sleep -Seconds 1
}
Ensure-App; Snap 'wm-03-list-light'
# Always dark
AltMenu $key['v']; Start-Sleep -Milliseconds 700; $ws.SendKeys('{DOWN}' * 6); Start-Sleep -Milliseconds 300; $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 3
Snap 'wm-04-list-dark'
AltMenu $key['v']; Start-Sleep -Milliseconds 700; $ws.SendKeys('{DOWN}' * 6); Start-Sleep -Milliseconds 300; $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 2
# themes 0..2
$open = if ($lang -eq 'ar') { '{LEFT}' } else { '{RIGHT}' }
foreach ($n in 0..2) {
  AltMenu $key['v']; Start-Sleep -Milliseconds 700; $ws.SendKeys('{DOWN}' * 7); Start-Sleep -Milliseconds 300
  $ws.SendKeys($open); Start-Sleep -Milliseconds 500
  if ($n -gt 0) { $ws.SendKeys('{DOWN}' * $n); Start-Sleep -Milliseconds 300 }
  $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 3; Snap ("wm-05-theme-{0:D2}" -f $n)
}
# interface size: 4th entry
AltMenu $key['v']; Start-Sleep -Milliseconds 700; $ws.SendKeys('{DOWN}' * 8); Start-Sleep -Milliseconds 300
$ws.SendKeys($open); Start-Sleep -Milliseconds 500; $ws.SendKeys('{DOWN}' * 3); $ws.SendKeys('{ENTER}'); Start-Sleep -Seconds 3; Snap 'wm-06-bigger-ui'
Get-ChildItem $data -Recurse -File | Select-Object FullName,Length | Out-File "$Out/$Pre-datafiles.txt"
Stop-Process -Id $script:p.Id -Force -ErrorAction SilentlyContinue; KillApp
