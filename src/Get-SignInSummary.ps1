<#
.SYNOPSIS
  Looks at Windows event ids for failed logins.
.DESCRIPTION
  Projected idea is to take Windows event id 4625 and output details for the user to get failed logins on the current machine.
.PARAMETER Example
  The example property where it will do specified action
.EXAMPLE
  .\Get-SignInSummary.ps1 -Property "Example" -Verbose
.NOTES
  Author: kittykrat
  Date: 2026-12-07
#>

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"Errors"=0; "Warnings"=0; "FailedLogins"=0}

Function Add-LogEntry($Level, $Message)
{
  $LogMessage = "$(Get-Timestamp) ${Level}: $Message"
  Add-Content -Path $LogFfile -Value $LogMessage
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
If (!Logfile) { $LogFile = "$PSScriptRoot\$now.log" }

Set-Content -Path $LogFile -Value "$(Get-TimeStamp) INFO: User $env:Username running the script from $env:computername"

###########################
### BEGINNING OF SCRIPT ###
###########################

$Count = (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625}).Count
Write-Host "`n`n$Count failed logons identified within the file."

$FailedAcc = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} |
Group-Object -Property {$_.Properties[5].Value |
Select-Object Count, @{Name='AccountName'; Expression{$_.Name}} |
Sort-Object Count -Descending |
Select-Object -First 1 -ExpandProperty AccountName
Write-Host "`n`n$FailedAcc had the most login failures." -ForegroundColor DarkCyan

$FailedIP = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} |
Group-Object -Property {$_.Properties[19].Value |
Select-Object Count, @{Name='IPAddress'; Expression{$_.Name}} |
Sort-Object Count -Descending |
Select-Object -First 1 -ExpandProperty IPAddress
Write-Host "`n`n$FailedIP is the IP assocaited with the most login failures." -ForegroundColor DarkCyan

Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} | ForEach-Object {
  [PSCustomObject]@{
    TimeCreated = $_.TimeCreated
    ComputerName = $_.MachineName
    AccountName = $_.Properties[5].Value
    'Workstation Name' = $_.Properties[13].Value
    'IP Address' $_.Properties [19].Value
  }
} | Format-Table -AutoSize

# Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} | Format-List *
$FailedLogCount = (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625}).Count
($Stats["FailedLogins"] += $FailedLogCount)


#####################
### END OF SCRIPT ###
#####################

Write-Host "`n`n############# `n### SUMMARY ###`n###############`n`n"
$Stats
Add-LogEntry "INFO" "Script has successfully completed."
