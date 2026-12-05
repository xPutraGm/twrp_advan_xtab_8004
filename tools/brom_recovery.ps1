param(
  [string]$Img = "D:\unisoc\good\vendor_boot_twrp10b_dualbot.img",
  [string]$Misc = "D:\unisoc\misc_recovery.img",
  [int]$WaitMin = 8
)
$ErrorActionPreference = "Continue"
$base = "D:\unisoc"; $t310 = "$base\t310"; $dump = "$base\dump"; $log = "$base\brom_now.log"
Set-Content $log "" -Encoding utf8
function L($m) { $l = ("{0}  {1}" -f (Get-Date -Format "HH:mm:ss"), $m); Add-Content $log $l -Encoding utf8; Write-Host $l }
function Brom { [bool](Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_1782&PID_4D00' }) }
function AdbRec { (adb devices 2>&1 | Out-String) -match '(?m)^\S+\s+recovery\s*$' }

Get-Process spd_dump -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force; L "killed spd $($_.Id)" }

# If a (possibly stale) BROM port is already present, require unplug first so we get a FRESH BROM.
if (Brom) {
  L "stale BROM present; UNPLUG USB to clear (max 4 min) ..."
  $d = (Get-Date).AddMinutes(4)
  while ((Get-Date) -lt $d) { if (-not (Brom)) { break }; Start-Sleep -Milliseconds 400 }
  if (Brom) { L "ABORT: port never disappeared"; exit 4 }
  L "port gone"
}
if (-not (Brom)) {
  L "no BROM yet; waiting max $WaitMin min (hold Vol Up+Vol Down, plug USB) ..."
  $d = (Get-Date).AddMinutes($WaitMin)
  while ((Get-Date) -lt $d) { if (Brom) { break }; Start-Sleep -Milliseconds 400 }
}
if (-not (Brom)) { L "ABORT: no BROM"; exit 5 }
L "BROM present; flushing in 2s"
Start-Sleep -Seconds 2

Copy-Item $Img "$t310\vb_flash.img" -Force
if ($Misc -ne "") { Copy-Item $Misc "$t310\misc_flash.img" -Force }
Set-Content "$dump\empty_stdin.txt" -Value "" -NoNewline

$argv = @("--verbose","1","--wait","60",
          "fdl","fdl1-dl.bin","0x5500",
          "fdl","fdl2-dl.bin","0x9efffe00",
          "exec","blk_size","0x3000",
          "partition_list","dev_part.xml",
          "w","vendor_boot_a","vb_flash.img")
if ($Misc -ne "") { $argv += @("w","misc","misc_flash.img") }
$argv += @("reset")
L ("argv: " + ($argv -join " "))

$p = Start-Process -FilePath "$t310\spd_dump.exe" -ArgumentList $argv `
      -WorkingDirectory $t310 `
      -RedirectStandardInput "$dump\empty_stdin.txt" `
      -RedirectStandardOutput "$dump\brom.out" `
      -RedirectStandardError "$dump\brom.err" `
      -NoNewWindow -PassThru
$done = $p.WaitForExit(300000)
if (-not $done) { $p.Kill(); L "spd_dump TIMEOUT" } else { L "spd_dump exit=$($p.ExitCode)" }

L "--- key lines ---"
Get-Content "$dump\brom.err" -ErrorAction SilentlyContinue |
  Select-String -Pattern "Write Part Done|usb_send failed|find port|fail|error|Total number|partition list saved|CHECK_BAUD|reset" |
  Select-Object -First 40 | ForEach-Object { L ("  " + $_.Line) }

L "--- wait recovery adb (max 4 min) ---"
$d = (Get-Date).AddMinutes(4); $state = "none"
while ((Get-Date) -lt $d) {
  if (AdbRec) { $state = "recovery"; break }
  if ((adb devices 2>&1 | Out-String) -match '(?m)^\S+\s+device\s*$') { $state = "adb"; break }
  Start-Sleep -Seconds 2
}
L "state=$state"
if ($state -eq "recovery") {
  Start-Sleep -Seconds 4
  L ("twrp=" + ((adb shell getprop ro.twrp.version 2>&1) -join "").Trim())
  L ("bootmode=" + ((adb shell getprop ro.bootmode 2>&1) -join "").Trim())
}
L "=== end ==="
