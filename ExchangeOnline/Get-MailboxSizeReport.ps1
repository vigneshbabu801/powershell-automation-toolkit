<#
.SYNOPSIS
    Reports Exchange Online mailbox sizes and quota usage.

.DESCRIPTION
    Read-only report of mailbox size, item count, and percentage of the
    ProhibitSendReceive quota used. Use -MinimumQuotaPercent to list only
    mailboxes approaching their limit.

    Connect first:
        Connect-ExchangeOnline

.PARAMETER MinimumQuotaPercent
    Only include mailboxes at or above this quota usage percentage (0-100).
    Default: 0 (all mailboxes).

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    Connect-ExchangeOnline
    .\Get-MailboxSizeReport.ps1 -MinimumQuotaPercent 80 -OutputPath .\mailboxes.csv

.NOTES
    Requires the ExchangeOnlineManagement module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [ValidateRange(0, 100)]
    [int]$MinimumQuotaPercent = 0,

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Get-ConnectionInformation -ErrorAction SilentlyContinue)) {
    throw 'Not connected to Exchange Online. Run: Connect-ExchangeOnline'
}

$report = Get-EXOMailbox -ResultSize Unlimited -Properties ProhibitSendReceiveQuota |
    ForEach-Object {
        $mailbox = $_
        $stats = Get-EXOMailboxStatistics -Identity $mailbox.UserPrincipalName

        $sizeBytes = $stats.TotalItemSize.Value.ToBytes()
        $quotaBytes = $mailbox.ProhibitSendReceiveQuota.Value.ToBytes()
        $percent = if ($quotaBytes -gt 0) {
                       [math]::Round(($sizeBytes / $quotaBytes) * 100, 1)
                   } else { $null }

        [pscustomobject]@{
            DisplayName       = $mailbox.DisplayName
            UserPrincipalName = $mailbox.UserPrincipalName
            RecipientType     = $mailbox.RecipientTypeDetails
            SizeGB            = [math]::Round($sizeBytes / 1GB, 2)
            QuotaGB           = [math]::Round($quotaBytes / 1GB, 2)
            QuotaPercentUsed  = $percent
            ItemCount         = $stats.ItemCount
            LastLogonTime     = $stats.LastLogonTime
        }
    } |
    Where-Object { $null -eq $_.QuotaPercentUsed -or $_.QuotaPercentUsed -ge $MinimumQuotaPercent } |
    Sort-Object QuotaPercentUsed -Descending

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) mailbox(es) to $OutputPath"
} else {
    $report
}
