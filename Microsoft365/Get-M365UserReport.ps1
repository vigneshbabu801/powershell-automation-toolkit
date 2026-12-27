<#
.SYNOPSIS
    Exports a Microsoft 365 user inventory via Microsoft Graph.

.DESCRIPTION
    Read-only inventory of Microsoft Entra ID users: account status,
    department, job title, assigned license count, and creation date.
    Useful for audits, license reviews, and joiner/leaver reconciliation.

    Connect first with least-privilege read scopes:
        Connect-MgGraph -Scopes 'User.Read.All'

.PARAMETER EnabledOnly
    Only include enabled accounts.

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    Connect-MgGraph -Scopes 'User.Read.All'
    .\Get-M365UserReport.ps1 -EnabledOnly -OutputPath .\m365-users.csv

.NOTES
    Requires the Microsoft.Graph module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [switch]$EnabledOnly,

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Get-MgContext)) {
    throw "Not connected to Microsoft Graph. Run: Connect-MgGraph -Scopes 'User.Read.All'"
}

$properties = 'DisplayName', 'UserPrincipalName', 'Mail', 'AccountEnabled',
              'Department', 'JobTitle', 'AssignedLicenses', 'CreatedDateTime',
              'UserType', 'EmployeeId'

$report = Get-MgUser -All -Property $properties |
    Where-Object { -not $EnabledOnly -or $_.AccountEnabled } |
    ForEach-Object {
        [pscustomobject]@{
            DisplayName       = $_.DisplayName
            UserPrincipalName = $_.UserPrincipalName
            Mail              = $_.Mail
            EmployeeId        = $_.EmployeeId
            Department        = $_.Department
            JobTitle          = $_.JobTitle
            AccountEnabled    = $_.AccountEnabled
            UserType          = $_.UserType
            LicenseCount      = @($_.AssignedLicenses).Count
            CreatedDateTime   = $_.CreatedDateTime
        }
    } |
    Sort-Object Department, DisplayName

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) user(s) to $OutputPath"
} else {
    $report
}
