param([string]$Img="",[int]$WaitSec=90)
$ErrorActionPreference="Continue"
$log="D:\unisoc\flash_safe.log"; Set-Content $log "" -Encoding utf8
function L($m){ $line=("{0}  {1}" -f (Get-Date -Format "HH:mm:ss"),$m); Add-Content $log $line -Encoding utf8; Write-Host $line }
function Sh($c){ ((adb shell $c 2>&1) -join "`n").Trim() }
function AdbRec { (adb devices 2>&1 | Out-String) -match '(?m)^\S+\s+recovery\s*$' }
if(-not $Img -or -not (Test-Path $Img)){ L "ABORT no image '$Img'"; exit 2 }
$md5=(Get-FileHash $Img -Algorithm MD5).Hash.ToLower(); $len=(Get-Item $Img).Length
$cnt=[int][Math]::Ceiling($len/4096)
L "image=$Img len=$len md5=$md5 cnt=$cnt"
if(-not (AdbRec)){ L "ABORT: not in recovery adb"; exit 3 }
L ("df -h:`n" + (Sh "df -h 2>/dev/null"))
$stagings=@('/sdcard','/external_sd','/storage/emulated/0','/cache','/data/local','/tmp')
$verified=$false; $used=$null
foreach($s in $stagings){
  $remote="$s/vbflash.img"
  L "--- staging $s ---"
  Sh "rm -f '$remote' 2>&1" | Out-Null
  adb push $Img $remote 2>&1 | Out-Null
  $sz = Sh "stat -c %s '$remote' 2>/dev/null"
  $dm = Sh "md5sum '$remote' 2>/dev/null"
  L "  size=$sz  md5=$dm"
  if( ($sz -match '^\d+$') -and ([int64]$sz -eq $len) -and ($dm -match $md5) ){
     L "  staged OK -> dd bs=1M"
     $ddo = Sh "dd if='$remote' of=/dev/block/by-name/vendor_boot_a bs=1048576 conv=fsync 2>&1; sync; echo SYNCED"
     L ("  dd out: " + ($ddo -replace "`r","`n"))
     $rb = Sh "dd if=/dev/block/by-name/vendor_boot_a bs=4096 count=$cnt 2>/dev/null | md5sum"
     L "  readback=$rb"
     if($rb -match $md5){ L "  VERIFIED: partition == image"; $verified=$true; $used=$s; break }
     else { L "  readback MISMATCH ($s)" }
  } else { L "  staging $s unusable (size/md5 mismatch)" }
}
if(-not $verified){ L "ABORT: no verified write; device NOT rebooted (still TWRP)"; exit 6 }
L "flash verified via staging=$used"
adb push D:\unisoc\misc_recovery.img /tmp/mr.img 2>&1 | Out-Null
L ("misc: " + (Sh "dd if=/tmp/mr.img of=/dev/block/by-name/misc bs=4096 conv=fsync 2>&1 | tail -1; sync"))
L "reboot -> recovery"
adb reboot 2>&1 | Out-Null
$d=(Get-Date).AddSeconds($WaitSec); $ok=$false
while((Get-Date) -lt $d){ if(AdbRec){$ok=$true;break}; Start-Sleep -Seconds 2 }
L "recovery adb=$ok"
if($ok){ Start-Sleep -Seconds 6; L ("twrp="+(Sh "getprop ro.twrp.version")); L ("bootmode="+(Sh "getprop ro.bootmode")); L ("keymaster/bin="+(Sh "ls -l /system/bin/keystore2 2>/dev/null || echo none")) }
exit 0
