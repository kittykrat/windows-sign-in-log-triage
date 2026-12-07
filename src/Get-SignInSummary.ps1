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
  [string]$Daysago = 4
)

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"FailedLogins:"=0; "MostFailures:"=""; "MostCommonIP:"=""; "TimeRange:"=""; "VerboseWasUsed:"="$false"; "Errors:"=0; "Warnings:"=0}

Function Add-LogEntry($Level, $Message)
{
  $LogMessage = "$(Get-Timestamp) ${Level}: $Message"
  Add-Content -Path $LogFfile -Value $LogMessage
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

If ($Daysago -eq 4) { 
	$StartDate = (Get-Date).AddDays(-4) 
	Add-Content -Path $LogFfile -Value "$(Get-Timestamp) INFO: User did not specify Daysago value, using defaults..."
} Else { 
	$StartDate = (Get-Date).AddDays(-$Daysago)
	Add-Content -Path $LogFfile -Value "$(Get-Timestamp) INFO: User specified Daysago value! Value: $Daysago"
}

If ($PSBoundParameters.ContainsKey('Verbose')) { 
	$Stats["VerboseWasUsed:"] "$true"
	Add-Content -Path $LogFfile -Value "$(Get-Timestamp) EVENT: Starting Script in Verbose mode!"
} Else { 
	$Stats["VerboseWasUsed:"] "$false"
}


###########################
### BEGINNING OF SCRIPT ###
###########################

$Count = (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue).Count
Add-Content -Path $LogFfile -Value "$(Get-Timestamp) INFO: $Count failed logons identified within the file."

$FailedAcc = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue |
Group-Object -Property {$_.Properties[5].Value |
Select-Object Count, @{Name='AccountName'; Expression{$_.Name}} |
Sort-Object Count -Descending |
Select-Object -First 1 -ExpandProperty AccountName
Add-Content -Path $LogFfile -Value "$(Get-Timestamp) INFO: $FailedAcc had the most login failures."

$FailedIP = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue |
Group-Object -Property {$_.Properties[19].Value |
Select-Object Count, @{Name='IPAddress'; Expression{$_.Name}} |
Sort-Object Count -Descending |
Select-Object -First 1 -ExpandProperty IPAddress
Add-Content -Path $LogFfile -Value "$(Get-Timestamp) INFO: $FailedIP is the IP assocaited with the most login failures."

Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue | ForEach-Object {
  [PSCustomObject]@{
    TimeCreated = $($_.TimeCreated).ToString("o")
    ComputerName = $_.MachineName
    AccountName = $_.Properties[5].Value
    'Workstation Name' = $_.Properties[13].Value
    'IP Address' $_.Properties [19].Value
  }
} | ConvertTo-Json | Set-Content -Path "$PSScriptRoot\output.json"

# Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} | Format-List *
$Stats["FailedLogins:"] += $Count
$Stats["MostFailures:"] = $Mostfailedloginacc
$Stats["MostCommonIP:"] = $Mostfailedip
$Stats["TimeRange:"] = "$Daysago Days ago"


#####################
### END OF SCRIPT ###
#####################

Write-Host " ############# `n### SUMMARY ###`n###############`n`n"
$Stats
Add-LogEntry "INFO" "Script has successfully completed."
