<#
.SYNOPSIS
    Exports an Active Directory user inventory report.

.DESCRIPTION
    Read-only inventory of AD user accounts: identity, department, manager,
    account status, last logon, and password age. Useful for audits,
    HR/IT reconciliation, and identity lifecycle reviews.

.PARAMETER SearchBase
    Optional OU distinguished name to scope the search,
    e.g. 'OU=Users,DC=example,DC=com'.

.PARAMETER EnabledOnly
    Only include enabled accounts.

.PARAMETER Server
    Optional domain controller to query.

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    .\Get-ADUserReport.ps1 -EnabledOnly -OutputPath .\ad-users.csv

.NOTES
    Requires the RSAT ActiveDirectory module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [string]$SearchBase,

    [switch]$EnabledOnly,

    [string]$Server,

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module ActiveDirectory -ErrorAction Stop

$getParams = @{
    Filter     = if ($EnabledOnly) { { Enabled -eq $true } } else { '*' }
    Properties = 'Department', 'Title', 'Manager', 'EmployeeID', 'LastLogonDate',
                 'PasswordLastSet', 'PasswordNeverExpires', 'WhenCreated', 'EmailAddress'
}
if ($SearchBase) { $getParams.SearchBase = $SearchBase }
if ($Server)     { $getParams.Server = $Server }

$report = Get-ADUser @getParams | ForEach-Object {
    [pscustomobject]@{
        Name                 = $_.Name
        SamAccountName       = $_.SamAccountName
        UserPrincipalName    = $_.UserPrincipalName
        EmailAddress         = $_.EmailAddress
        EmployeeID           = $_.EmployeeID
        Department           = $_.Department
        Title                = $_.Title
        Manager              = $_.Manager
        Enabled              = $_.Enabled
        LastLogonDate        = $_.LastLogonDate
        PasswordLastSet      = $_.PasswordLastSet
        PasswordAgeDays      = if ($_.PasswordLastSet) {
                                   [int]((Get-Date) - $_.PasswordLastSet).TotalDays
                               } else { $null }
        PasswordNeverExpires = $_.PasswordNeverExpires
        WhenCreated          = $_.WhenCreated
        DistinguishedName    = $_.DistinguishedName
    }
} | Sort-Object Department, Name

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) user(s) to $OutputPath"
} else {
    $report
}
