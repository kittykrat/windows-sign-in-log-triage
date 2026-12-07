[CmdletBinding()]
param()

. "$PSScriptRoot\Get-FailedSignInEvents.ps1"
Get-FailedSignIns -Daysago 4
