# Startet den Prüfbefehl unter Windows aus PowerShell: game\tools\check.ps1
# Die eigentliche Prüfung steht in check.sh, damit es sie nur einmal gibt.
# Dieses Skript sucht nur die Bash, die mit Git für Windows installiert wird.

. "$PSScriptRoot\find_bash.ps1"
& (Find-GitBash) "$PSScriptRoot\check.sh" @args
exit $LASTEXITCODE
