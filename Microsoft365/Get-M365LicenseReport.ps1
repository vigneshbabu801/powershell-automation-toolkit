<#
.SYNOPSIS
    Reports Microsoft 365 license usage via Microsoft Graph.

.DESCRIPTION
    Read-only report of subscribed license SKUs: purchased units, assigned
    units, and available units. Helps spot wasted licenses and plan renewals.

    Connect first with least-privilege read scopes:
        Connect-MgGraph -Scopes 'Organization.Read.All'

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    Connect-MgGraph -Scopes 'Organization.Read.All'
    .\Get-M365LicenseReport.ps1 -OutputPath .\licenses.csv

.NOTES
    Requires the Microsoft.Graph module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Get-MgContext)) {
    throw "Not connected to Microsoft Graph. Run: Connect-MgGraph -Scopes 'Organization.Read.All'"
}

$report = Get-MgSubscribedSku -All | ForEach-Object {
    $purchased = $_.PrepaidUnits.Enabled
    $assigned  = $_.ConsumedUnits
    [pscustomobject]@{
        SkuPartNumber   = $_.SkuPartNumber
        SkuId           = $_.SkuId
        PurchasedUnits  = $purchased
        AssignedUnits   = $assigned
        AvailableUnits  = $purchased - $assigned
        PercentAssigned = if ($purchased -gt 0) {
                              [math]::Round(($assigned / $purchased) * 100, 1)
                          } else { $null }
        CapabilityStatus = $_.CapabilityStatus
    }
} | Sort-Object SkuPartNumber

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) license SKU(s) to $OutputPath"
} else {
    $report
}
