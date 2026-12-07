<#
.SYNOPSIS
  Looks at Windows event ids for failed logins.
.DESCRIPTION
  Projected idea is to take Windows event id 4625 and output details for the user to get failed logins on the current machine.
.PARAMETER Daysago
  Specify how many days you want to go back and search the logs.
.EXAMPLE
  .\Get-SignInSummary.ps1 -Property "Example" -Verbose
.NOTES
  Author: kittykrat
  Date: 2026-12-07
#>
[CmdletBinding()]
  param(
)

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"VerboseWasUsed:"="$false"; "Errors:"=0; "Warnings:"=0}

Function Add-LogEntry($Level, $Message)
{
  $LogMessage = "$(Get-Timestamp) ${Level}: $Message"
  Add-Content -Path $LogFile -Value $LogMessage
  Switch ($Level) {
  "WARNING" { $Stats["Warnings:"]++ ; Break}
  "ERROR" { $Stats["Errors:"]++ ; Break}
  }
}

# Used to get formatted timestamp to use in logfile
Function Get-TimeStamp
{
  Return "[{0:MM/dd/yy} {0:HH:mm:ss}]" -f (Get-Date)
}

# If no LogFile was name was defined, set LogFile name
$Now = Get-Date -Format "yyyy-dd-MM_hh-mm-ss"
$LogFile = "$PSScriptRoot\FailedSignins.$Now.log"

Set-Content -Path $LogFile -Value "$(Get-TimeStamp) INFO: User $env:Username running the script from $env:computername"

If ($PSBoundParameters.ContainsKey('Verbose')) { 
	$Stats["VerboseWasUsed:"] = "$true"
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) EVENT: Starting Script in Verbose mode!"
} Else { 
	$Stats["VerboseWasUsed:"] = "$false"
}

###########################
### BEGINNING OF SCRIPT ###
###########################

Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625}

#####################
### END OF SCRIPT ###
#####################

#Write-Host " ############# `n### SUMMARY ###`n###############`n`n"
#$Stats
Add-LogEntry "INFO" "Script has successfully completed."
