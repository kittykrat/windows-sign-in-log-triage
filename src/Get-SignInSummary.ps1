<#
.SYNOPSIS
  A brief description of what the script does.
.DESCRIPTION
  A detailed description of the script's logic, prerequisites, and intent.
.PARAMETER Example
  The example property where it will do specified action
.EXAMPLE
  .\gather_failed_logins.ps1 -Property "Example" -Verbose
.NOTES
  Author: YOUR NAME HERE
  Date: 2026-12-04
#>

[CmdletBinding()]
param (
  [string]$Example
)

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"Errors"=0; "Warnings"=0}

Function Add-LogEntry($Level, $Message)
{
  $LogMessage = "$(Get-Timestamp) ${Level}: $Message"
  Add-Content -Path $LogFile -Value $LogMessage
  Switch ($Level) {
  "WARNING" { $Stats["Warnings"]++ ; Break}
  "ERROR" { $Stats["Errors"]++ ; Break}
  }
}

# Used to get formatted timestamp to use in logfile
Function Get-TimeStamp
{
  Return "[{0:MM/dd/yy} {0:HH:mm:ss}]" -f (Get-Date)
}

# If no LogFile was name was defined, set LogFile name
$now = Get-Date -Format "yyyy-dd-MM_hh-mm-ss"
$LogFile = "$PSScriptRoot\$now.log"

Set-Content -Path $LogFile -Value "$(Get-TimeStamp) INFO: User $env:Username running the script from $env:computername"

###########################
### BEGINNING OF SCRIPT ###
###########################

# <INSERT YOUR SCRIPT HERE>

#####################
### END OF SCRIPT ###
#####################

Write-Host "`n`n############# `n### SUMMARY ###`n###############`n`n"
$Stats
Add-LogEntry "INFO" "Script has successfully completed."
