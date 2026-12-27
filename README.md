# PowerShell Automation Toolkit

Safe, read-only PowerShell scripts for Active Directory, Microsoft 365, and Exchange Online administration — the kind of reporting and audit automation IT teams run every week.

Every script in this toolkit is:

- **Read-only** — nothing is created, changed, or deleted
- **Parameterized** — no hard-coded servers, tenants, domains, or credentials
- **CSV-friendly** — export clean reports for audits, reviews, and cleanup projects
- **Documented** — comment-based help on every script (`Get-Help .\Script.ps1 -Full`)

## Scripts

### Active Directory (`ActiveDirectory/`)

| Script | What it does |
| --- | --- |
| `Get-InactiveADUsers.ps1` | Finds enabled users who have not logged on in X days (access-review / cleanup candidates) |
| `Get-ADUserReport.ps1` | Full user inventory: department, manager, last logon, password age, account status |
| `Get-GroupMembershipReport.ps1` | Exports members of one or more AD groups (recursive option) for access reviews |

### Microsoft 365 (`Microsoft365/`)

| Script | What it does |
| --- | --- |
| `Get-M365LicenseReport.ps1` | License SKUs: purchased, assigned, available — plus users per license (Microsoft Graph) |
| `Get-M365UserReport.ps1` | User inventory with account status, licenses, department, and creation date (Microsoft Graph) |

### Exchange Online (`ExchangeOnline/`)

| Script | What it does |
| --- | --- |
| `Get-MailboxSizeReport.ps1` | Mailbox sizes, item counts, and quota usage percentage |

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Active Directory scripts: RSAT `ActiveDirectory` module, run from a domain-joined machine or with `-Server` / `-Credential`
- Microsoft 365 scripts: `Microsoft.Graph` module (`Install-Module Microsoft.Graph -Scope CurrentUser`), connected with least-privilege read scopes (`User.Read.All`, `Organization.Read.All`)
- Exchange script: `ExchangeOnlineManagement` module, connected with `Connect-ExchangeOnline`

## Examples

```powershell
# Inactive AD users (90+ days), exported to CSV
.\ActiveDirectory\Get-InactiveADUsers.ps1 -DaysInactive 90 -OutputPath .\inactive-users.csv

# Full AD user inventory for one OU
.\ActiveDirectory\Get-ADUserReport.ps1 -SearchBase 'OU=Users,DC=example,DC=com' -OutputPath .\ad-users.csv

# Group membership for an access review
.\ActiveDirectory\Get-GroupMembershipReport.ps1 -GroupName 'VPN-Users','Finance-App' -Recursive -OutputPath .\groups.csv

# Microsoft 365 license usage
.\Microsoft365\Get-M365LicenseReport.ps1 -OutputPath .\licenses.csv

# Mailbox sizes over 80% of quota
.\ExchangeOnline\Get-MailboxSizeReport.ps1 -MinimumQuotaPercent 80 -OutputPath .\mailboxes.csv
```

## Safety notes

- These scripts never modify anything. Review the output before using it for cleanup or deprovisioning decisions.
- `LastLogonDate` in AD is replicated with delay; treat inactive-user reports as candidates for review, not proof.
- Run with least-privilege accounts. Reports contain employee data — store and share them accordingly.
- No credentials are stored in this repo. Authentication is handled by your existing session / interactive sign-in.

## About

Maintained by [Vignesh Babu](https://github.com/vigneshbabu801) — DevOps & IT Automation Engineer (ServiceNow, Microsoft 365, Active Directory, Kubernetes/OpenShift, Python, PowerShell).

Related project: [Identity Lifecycle Hub](https://github.com/vigneshbabu801/identity-lifecycle-hub) — approval-driven onboarding/offboarding automation across ServiceNow, AD, Microsoft 365, and Exchange.
