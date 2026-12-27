<#
.SYNOPSIS
    Exports Active Directory group membership for access reviews.

.DESCRIPTION
    Read-only report listing the members of one or more AD groups.
    With -Recursive, nested group members are expanded so reviewers see
    the effective list of people with access.

.PARAMETER GroupName
    One or more group names (SamAccountName or distinguished name).

.PARAMETER Recursive
    Expand nested groups to list effective members.

.PARAMETER Server
    Optional domain controller to query.

.PARAMETER OutputPath
    Optional CSV file path. If omitted, results are written to the pipeline.

.EXAMPLE
    .\Get-GroupMembershipReport.ps1 -GroupName 'VPN-Users','Finance-App' -Recursive -OutputPath .\groups.csv

.NOTES
    Requires the RSAT ActiveDirectory module. Read-only; makes no changes.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string[]]$GroupName,

    [switch]$Recursive,

    [string]$Server,

    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module ActiveDirectory -ErrorAction Stop

$report = foreach ($group in $GroupName) {
    $memberParams = @{ Identity = $group }
    if ($Recursive) { $memberParams.Recursive = $true }
    if ($Server)    { $memberParams.Server = $Server }

    try {
        $members = Get-ADGroupMember @memberParams
    } catch {
        Write-Warning "Could not read group '$group': $($_.Exception.Message)"
        continue
    }

    foreach ($member in $members) {
        $enabled = $null
        $department = $null
        if ($member.objectClass -eq 'user') {
            $userParams = @{ Identity = $member.SamAccountName; Properties = 'Department' }
            if ($Server) { $userParams.Server = $Server }
            $user = Get-ADUser @userParams
            $enabled = $user.Enabled
            $department = $user.Department
        }

        [pscustomobject]@{
            Group          = $group
            MemberName     = $member.Name
            SamAccountName = $member.SamAccountName
            ObjectClass    = $member.objectClass
            Enabled        = $enabled
            Department     = $department
        }
    }
}

$report = $report | Sort-Object Group, MemberName

if ($OutputPath) {
    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Exported $($report.Count) membership row(s) to $OutputPath"
} else {
    $report
}
