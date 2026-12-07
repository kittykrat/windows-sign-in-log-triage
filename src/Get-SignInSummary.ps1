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

$Stats = [ordered]@{"FailedLogins:"=0; "MostFailures:"="NULL"; "MostCommonIP:"="NULL"; "TimeRange:"=""; "VerboseWasUsed:"="$false"; "Errors:"=0; "Warnings:"=0}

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

If ($Daysago -eq 4) { 
	$StartDate = (Get-Date).AddDays(-4) 
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: User did not specify Daysago value, using defaults..."
} Else { 
	$StartDate = (Get-Date).AddDays(-$Daysago)
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: User specified Daysago value! Value: $Daysago"
}

If ($PSBoundParameters.ContainsKey('Verbose')) { 
	$Stats["VerboseWasUsed:"] = "$true"
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) EVENT: Starting Script in Verbose mode!"
} Else { 
	$Stats["VerboseWasUsed:"] = "$false"
}

[CmdletBinding()]
param(
    [ValidateRange(1, 365)]
    [int]$DaysAgo = 4
)

function Get-SignInSummary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object[]]$Events
    )

    $accountGroups = @(
        $Events |
            Where-Object AccountName |
            Group-Object AccountName |
            Sort-Object Count -Descending
    )

    $ipGroups = @(
        $Events |
            Where-Object IPAddress |
            Group-Object IPAddress |
            Sort-Object Count -Descending
    )

    [pscustomobject]@{
        FailedLogins = $Events.Count
        MostFailures = if ($accountGroups.Count) { $accountGroups[0].Name } else { $null }
        MostCommonIP = if ($ipGroups.Count) { $ipGroups[0].Name } else { $null }
    }
}

# Script's main work: get events, turn them into records, summarize, and report.
$startDate = (Get-Date).AddDays(-$DaysAgo)

$events = @(
    Get-WinEvent -FilterHashtable @{
        LogName   = 'Security'
        Id        = 4625
        StartTime = $startDate
    } |
    ForEach-Object {
        [pscustomobject]@{
            AccountName = $_.Properties[5].Value
            IPAddress   = $_.Properties[19].Value
            TimeCreated = $_.TimeCreated
        }
    }
)

$summary = Get-SignInSummary -Events $events
$summary

###########################
### BEGINNING OF SCRIPT ###
###########################

# Queries using the $StartDate value that gets specified earlier to check X days ago where X is the value "$Daysago" subtracted by today's date.
$Count = (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue).Count

# We evaluate the value of the $Count to see our next action.
If ($Count -eq 0){
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) WARNING: No Events found within selected time range.""
	Write-Warning "WARNING: No Events found within selected time range."
	$Stats["Warnings:"]++
} Else {
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: $Count failed logons identified within the file."

	Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue | ForEach-Object {
	  [PSCustomObject]@{
	    TimeCreated = $($_.TimeCreated).ToString("o")
	    AccountName = $_.Properties[5].Value
		ComputerName = $_.Properties[13].Value
	    'IP Address' $_.Properties [19].Value
	  }
	} | ConvertTo-Json | Set-Content -Path "$PSScriptRoot\output.json"
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: Successfully exported to JSON."
	Add-Content -Path $LogFile -Value "$(Get-Timestamp) FILECREATED: $PSScriptRoot\Output\output.json"

	# Querying the User Account that is associated with the most failed logins on the device.
	$Mostfailedloginacc = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue |
	Group-Object -Property {$_.Properties[5].Value |
	Select-Object Count, @{Name='AccountName'; Expression{$_.Name}} |
	Sort-Object Count -Descending |
	Select-Object -First 1 -ExpandProperty AccountName
	
	If ([string]::IsNullOrWhiteSpace($Mostfailedloginacc)) {
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) ERROR: No user was able to be identified."
		Write-Host "ERROR: No user was able to be identified."
		$Stats["Errors:"]++
	} Else {
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: $Mostfailedloginacc had the most login failures."
	}

	# Querying the IP that is associated with the most failed logins on the device.
	$Mostfailedip = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=$($StartDate)} -Verbose:$false -ErrorAction SilentlyContinue |
	Group-Object -Property {$_.Properties[19].Value |
	Select-Object Count, @{Name='IPAddress'; Expression{$_.Name}} |
	Sort-Object Count -Descending |
	Select-Object -First 1 -ExpandProperty IPAddress

	If ([string]::IsNullOrWhiteSpace($Mostfailedip)) {
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) ERROR: No IP was able to be identified."
		Write-Host "ERROR: No IP was able to be identified."
		$Stats["Errors:"]++
	} Else {
		Add-Content -Path $LogFile -Value "$(Get-Timestamp) INFO: $Mostfailedip is the IP assocaited with the most login failures."
	}
	$Stats["MostFailures:"] = $Mostfailedloginacc
	$Stats["MostCommonIP:"] = $Mostfailedip
}
# Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} | Format-List *
$Stats["FailedLogins:"] += $Count
$Stats["TimeRange:"] = "$Daysago Days ago"

#####################
### END OF SCRIPT ###
#####################

Write-Host " ############# `n### SUMMARY ###`n###############`n`n"
$Stats
Add-LogEntry "INFO" "Script has successfully completed."
