# Windows PowerShell 5.1. The packager joins the statements in a single quoted -Command argument.
# Keep the command ASCII, without double quotes, percent signs or trailing backslashes.
$ErrorActionPreference = 'Stop';
$ProgressPreference = 'SilentlyContinue';
$r = [ordered]@{time=Get-Date -Format 'dd.MM.yyyy HH:mm'; cpu=@(); startup=@(); partial=$false};
function probe($class, $props) {
    Get-CimInstance -ClassName $class -Property $props -OperationTimeoutSec 6;
};
Write-Host '[1/4] Windows und Arbeitsspeicher';
try {
    $os = probe Win32_OperatingSystem @('Caption','LastBootUpTime','FreePhysicalMemory','TotalVisibleMemorySize');
    $r.os = $os.Caption;
    $r.total = 1KB * $os.TotalVisibleMemorySize;
    $r.available = 1KB * $os.FreePhysicalMemory;
    $r.hours = [math]::Floor(((Get-Date) - $os.LastBootUpTime).TotalHours);
} catch {};
try { $r.chip = (probe Win32_Processor 'Name' | Select-Object -First 1).Name.Trim() } catch {};
try {
    $r.ramApps = @(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 -Property ProcessName,WorkingSet64);
} catch {};
Write-Host '[2/4] Prozessor - fuenf Messungen';
try {
    for ($i=0; $i -lt 5; $i++) {
        if ($i) { Start-Sleep -Seconds 1 };
        $v = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Processor -Filter 'Name=''_Total''' -Property PercentProcessorTime -OperationTimeoutSec 6;
        if ($null -ne $v.PercentProcessorTime) { $r.cpu += [int]$v.PercentProcessorTime };
    };
} catch {};
Write-Host '[3/4] Speicherplatz und Zustand der Laufwerke';
try {
    $d = [IO.DriveInfo]::new($env:SystemDrive + '\');
    $r.drive = $env:SystemDrive;
    $r.size = $d.TotalSize;
    $r.free = $d.AvailableFreeSpace;
} catch {};
try {
    $r.disks = @(Get-CimInstance -Namespace root\Microsoft\Windows\Storage -ClassName MSFT_PhysicalDisk -Property HealthStatus -OperationTimeoutSec 8 | ForEach-Object { if ($null -eq $_.HealthStatus) { -1 } else { [int]$_.HealthStatus } });
} catch {};
Write-Host '[4/4] Autostart und alte temporaere Dateien';
foreach ($key in @('HKCU:\Software','HKLM:\Software','HKLM:\Software\WOW6432Node')) {
    try {
        $path = $key + '\Microsoft\Windows\CurrentVersion\Run';
        if (Test-Path -LiteralPath $path) {
            $r.startup += @((Get-Item -LiteralPath $path).GetValueNames());
        };
    } catch { $r.partial=$true };
};
foreach ($place in @('Startup','CommonStartup')) {
    try {
        $dir=[Environment]::GetFolderPath($place);
        if ($dir -and [IO.Directory]::Exists($dir)) {
            $r.startup += @(Get-ChildItem -LiteralPath $dir -File | Select-Object -ExpandProperty BaseName);
        } else { $r.partial=$true };
    } catch { $r.partial=$true };
};
# Stay on the local drive. Never descend into subdirectories or follow reparse points.
try {
    $root = [IO.DirectoryInfo]::new([IO.Path]::GetTempPath());
    if ($root.FullName -notmatch '^[A-Za-z]:\\' -or [IO.DriveInfo]::new($root.Root.FullName).DriveType -ne [IO.DriveType]::Fixed -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'TEMP' };
    $limit = (Get-Date).AddDays(-7);
    $clock = [Diagnostics.Stopwatch]::StartNew();
    $t = @{files=0; bytes=[long]0; partial=$false};
    $seen = 0;
    foreach ($f in $root.EnumerateFiles()) {
        if ((++$seen -gt 10000) -or ($clock.Elapsed.TotalSeconds -gt 4)) { $t.partial=$true; break };
        try {
            if (($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or ($f.LastWriteTime -ge $limit)) { continue };
            $t.bytes += $f.Length;
            $t.files++;
        } catch { $t.partial=$true };
    };
    $r.temp = $t;
} catch {};
# JSON is data only. Keep the report independent of network access and system locale.
try {
    $source = [IO.File]::ReadAllText($env:LUMA_SOURCE);
    $start = $source.LastIndexOf('<!doctype html>');
    if ($start -lt 0) { throw 'Vorlage fehlt' };
    $json = ConvertTo-Json -InputObject $r -Depth 5 -Compress;
    $json = $json.Replace('<','\u003c').Replace('>','\u003e').Replace('&','\u0026');
    $html = $source.Substring($start).Replace('LUMA_DATA_HERE',$json);
    $outdir = [IO.Path]::Combine([Environment]::GetFolderPath('LocalApplicationData'),'Luma-PC-Doctor');
    [void][IO.Directory]::CreateDirectory($outdir);
    $file = [IO.Path]::Combine($outdir,('Check-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [IO.Path]::GetRandomFileName() + '.html'));
    $stream = [IO.File]::Open($file,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write);
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($html);
        $stream.Write($bytes,0,$bytes.Length);
    } finally { $stream.Dispose() };
    Write-Output $file;
    if ($env:LUMA_TEST -ne '1') { Start-Process -FilePath $file };
} catch { Write-Host 'Bericht konnte nicht erstellt oder geoeffnet werden.'; exit 1 };
