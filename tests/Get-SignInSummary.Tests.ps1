<#
PESTER TEST FILE FOR Get-SignInSummary.ps1
#>

BeforeAll {
    . "$PSScriptRoot/../src/Get-SignInSummary.ps1"
}

$ErrorActionPreference = "Stop"

$Stats = [ordered]@{"Errors"=0; "Warnings"=0}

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
$LogFile = "$PSScriptRoot\$now.log"

Set-Content -Path $LogFile -Value "$(Get-TimeStamp) INFO: User $env:Username running the script from $env:computername"

###########################
### BEGINNING OF SCRIPT ###
###########################

# a useful test suite would cover at least valid 4625 events, ignored event types, duplicate source IPs, missing fields, empty input, and invalid timestamps.

Describe "Get-SignInSummary" {
    It "Counts one failed sign-in" {
        $events = @(
            [pscustomobject]@{
                EventId = 4625
                Account = "alice"
                IpAddress = "192.0.2.10"
                TimeCreated = [datetime]"2026-01-10 10:30:00"
            }
        )

        $result = Get-SignInSummary -Events $events

        $result.TotalFailures | Should -Be 1
    }
}

#####################
### END OF SCRIPT ###
#####################

Write-Host "`n`n############# `n### SUMMARY ###`n###############`n`n"
$Stats
Add-LogEntry "INFO" "Script has successfully completed."
