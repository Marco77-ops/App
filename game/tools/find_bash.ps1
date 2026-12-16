# Sucht die Bash von Git für Windows. Wird von check.ps1 und screenshots.ps1 eingebunden.
# Das "bash" im PATH ist unter Windows oft die WSL-Bash, die hier nicht passt.

function Find-GitBash {
	$candidates = @(
		"$env:ProgramFiles\Git\bin\bash.exe",
		"${env:ProgramFiles(x86)}\Git\bin\bash.exe",
		"$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
	)
	$git = Get-Command git -ErrorAction SilentlyContinue
	if ($git) {
		# git.exe liegt in <Git>\cmd oder <Git>\bin, die Bash immer in <Git>\bin.
		$candidates += Join-Path (Split-Path (Split-Path $git.Source)) "bin\bash.exe"
	}
	foreach ($candidate in $candidates) {
		if ($candidate -and (Test-Path $candidate)) {
			return $candidate
		}
	}
	Write-Error "Git Bash wurde nicht gefunden. Bitte Git installieren: https://git-scm.com/download/win"
	exit 127
}
