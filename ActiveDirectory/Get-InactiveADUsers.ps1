<#
.SYNOPSIS
    Reports enabled Active Directory users who have not logged on recently.

.DESCRIPTION
    Read-only report for access reviews and account cleanup projects.
    Finds enabled user accounts whose LastLogonDate is older than the
    specified threshold (or who have never logged on), excluding accounts
    created recently so new joiners are not flagged.

    Note: LastLogonDate is replicated between domain controllers with a
    delay (up to ~14 days by default). Treat results as review candidates,
    not proof that an account is unused.

.PARAMETER DaysInactive
    Days since last logon to consider an account inactive. Default: 90.

.PARAMETER SearchBase
    Optional OU distinguished name to scope the search,
    e.g. 'OU=Users,DC=example,DC=com'.

.PARAMETER Server
    Optional domain controller to query.

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    .\Get-InactiveADUsers.ps1 -DaysInactive 90 -OutputPath .\inactive.csv

.EXAMPLE
    .\Get-InactiveADUsers.ps1 -DaysInactive 180 | Format-Table Name, LastLogonDate, Department

.NOTES
    Requires the RSAT ActiveDirectory module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 3650)]
    [int]$DaysInactive = 90,

    [string]$SearchBase,

    [string]$Server,

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module ActiveDirectory -ErrorAction Stop

$cutoff = (Get-Date).AddDays(-$DaysInactive)

$getParams = @{
    Filter     = { Enabled -eq $true }
    Properties = 'LastLogonDate', 'Department', 'Title', 'Manager', 'WhenCreated', 'PasswordLastSet'
}
if ($SearchBase) { $getParams.SearchBase = $SearchBase }
if ($Server)     { $getParams.Server = $Server }

$report = Get-ADUser @getParams |
    Where-Object {
        $_.WhenCreated -lt $cutoff -and
        ($null -eq $_.LastLogonDate -or $_.LastLogonDate -lt $cutoff)
    } |
    ForEach-Object {
        [pscustomobject]@{
            Name              = $_.Name
            SamAccountName    = $_.SamAccountName
            UserPrincipalName = $_.UserPrincipalName
            Department        = $_.Department
            Title             = $_.Title
            Manager           = $_.Manager
            LastLogonDate     = $_.LastLogonDate
            DaysSinceLogon    = if ($_.LastLogonDate) {
                                    [int]((Get-Date) - $_.LastLogonDate).TotalDays
                                } else { $null }
            PasswordLastSet   = $_.PasswordLastSet
            WhenCreated       = $_.WhenCreated
            DistinguishedName = $_.DistinguishedName
        }
    } |
    Sort-Object LastLogonDate

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) inactive user(s) to $OutputPath"
} else {
    $report
}
