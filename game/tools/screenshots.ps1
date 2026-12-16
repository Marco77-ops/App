# Startet das Bildschirmfoto-Werkzeug unter Windows aus PowerShell: game\tools\screenshots.ps1
# Die eigentliche Arbeit steht in screenshots.sh und screenshots.gd.

. "$PSScriptRoot\find_bash.ps1"
& (Find-GitBash) "$PSScriptRoot\screenshots.sh" @args
exit $LASTEXITCODE
