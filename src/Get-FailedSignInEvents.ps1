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
  [int]$Daysago = 1
)

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"TimeRange:"="NULL"; "VerboseWasUsed:"="$false"; "Errors:"=0; "Warnings:"=0}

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
$Now = Get-Date -Format "yyyy-MM-dd_hh-mm-ss"
$LogFile = "$PSScriptRoot\FailedSignins.$Now.log"

Set-Content -Path $LogFile -Value "$(Get-TimeStamp) INFO: User $env:Username running the script from $env:computername"

Function CalcDaysAgo($Daysago) {
	If ($Daysago -eq 1) { 
		$StartDate = (Get-Date).AddDays(-1) 
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: User did not specify Daysago value, using defaults..."
	} Else { 
		$StartDate = (Get-Date).AddDays(-$Daysago)
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: User specified Daysago value! Value: $Daysago"
	}
	Return $StartDate
}

If ($PSBoundParameters.ContainsKey('Verbose')) { 
	$Stats["VerboseWasUsed:"] = "$true"
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) EVENT: Starting Script in Verbose mode!"
} Else { 
	$Stats["VerboseWasUsed:"] = "$false"
}

###########################
### BEGINNING OF SCRIPT ###
###########################
Function Get-FailedSignIns {
CalcDaysAgo
		$events = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue | ForEach-Object {
	  		[PSCustomObject]@{
			    TimeCreated = $($_.TimeCreated).ToString("o")
			    AccountName = $_.Properties[5].Value
				ComputerName = $_.Properties[13].Value
			    'IP Address' $_.Properties [19].Value
		}
	}
	Return $events
}
#####################
### END OF SCRIPT ###
#####################

#Write-Host " ############# `n### SUMMARY ###`n###############`n`n"
#$Stats
Add-LogEntry "INFO" "Script has successfully completed."
