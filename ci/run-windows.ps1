# For each case: a picture of the window while it is active, then while another process's window has deactivated it
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms, System.Drawing
Add-Type -Namespace Repro -Name Native -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
'@
[void][Repro.Native]::SetProcessDPIAware()
New-Item -ItemType Directory -Force results | Out-Null
$exe = (Get-ChildItem -Recurse -Filter Repro.exe bin/Release | Select-Object -First 1).FullName

function Switch-To($handle) {
	# Windows lets a script move the foreground only right after input, so send an Alt press first
	[Repro.Native]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero)
	[Repro.Native]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
	[void][Repro.Native]::SetForegroundWindow($handle)
	Start-Sleep -Seconds 3
}

function Save-Window($handle, $path) {
	$rect = New-Object Repro.Native+Rect
	[void][Repro.Native]::GetWindowRect($handle, [ref]$rect)
	$picture = [System.Drawing.Bitmap]::new($rect.Right - $rect.Left, $rect.Bottom - $rect.Top)
	[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen($rect.Left, $rect.Top, 0, 0, $picture.Size)
	$picture.Save($path)
	return $rect
}

$cases = ((Get-Content ci/cases.sh | Select-String '^cases="(.*)"').Matches[0].Groups[1].Value) -split ' '
$failed = $false

foreach ($case in $cases) {
	$log = Join-Path $PWD "results/windows-$case.log"
	$env:REPRO_CASE = $case
	$env:REPRO_LOG = $log
	$app = Start-Process $exe -PassThru

	foreach ($attempt in 1..90) {
		Start-Sleep -Seconds 1
		if ($app.HasExited -or ((Test-Path $log) -and (Select-String -Path $log -SimpleMatch "case=$case READY" -Quiet))) { break }
	}

	$app.Refresh()
	$handle = $app.MainWindowHandle
	# Topmost, so that no other window covers the title in a picture; it can still be deactivated
	[void][Repro.Native]::SetWindowPos($handle, [IntPtr](-1), 0, 0, 0, 0, 0x13)
	Switch-To $handle
	Write-Host "$case active: repro is in front: $([Repro.Native]::GetForegroundWindow() -eq $handle)"

	$window = [System.Windows.Automation.AutomationElement]::FromHandle($handle)
	$title = $window.FindFirst('Descendants', [System.Windows.Automation.PropertyCondition]::new([System.Windows.Automation.AutomationElement]::NameProperty, 'TITLEBAR'))
	$frame = $title.Current.BoundingRectangle
	$rect = Save-Window $handle (Join-Path $PWD "results/windows-$case-active.png")
	Add-Content -Path $log -Value ("TITLEBARREPRO case={0} TITLE x={1} y={2} width={3} height={4} window={5}" -f $case, [int]($frame.X - $rect.Left), [int]($frame.Y - $rect.Top), [int]$frame.Width, [int]$frame.Height, ($rect.Right - $rect.Left))

	$other = Start-Process powershell -ArgumentList '-NoProfile', '-File', 'ci/other-window.ps1' -PassThru
	foreach ($attempt in 1..30) {
		Start-Sleep -Seconds 1
		$other.Refresh()
		if ($other.MainWindowTitle -eq 'Another app') { break }
	}

	Switch-To $other.MainWindowHandle
	Write-Host "$case inactive: other window is in front: $([Repro.Native]::GetForegroundWindow() -eq $other.MainWindowHandle)"
	[void](Save-Window $handle (Join-Path $PWD "results/windows-$case-inactive.png"))

	Get-Content $log
	foreach ($state in 'active', 'inactive') {
		$measure = python ci/measure.py "results/windows-$case-$state.png" $log $case
		"MEASURE windows case=$case state=$state $measure" | Tee-Object -FilePath results/windows-results.txt -Append
	}

	python ci/check.py windows $case $log | Tee-Object -FilePath results/windows-results.txt -Append
	if ($LASTEXITCODE -ne 0) { $failed = $true }

	Stop-Process -Id $other.Id -Force
	Stop-Process -Id $app.Id -Force
	Start-Sleep -Seconds 1
}

if ($failed) { exit 1 }
