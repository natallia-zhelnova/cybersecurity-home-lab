# IAM Cloud Lab: Microsoft Entra ID Administration & Least Privilege

The cloud continuation of my [Active Directory lab](../iam-active-directory/): the same employees and departments, now in a Microsoft Entra ID tenant. I secured admin access, provisioned users and groups with Microsoft Graph PowerShell, assigned an admin role under least privilege, and tested each control as a non-admin user.

**Status:** stages 1–2 complete, plus a simulated suspicious sign-in investigation (12/2026). Next: MFA, Conditional Access, SAML SSO and PIM on an Entra ID P2 trial.

## Skills demonstrated

| Area | What I did |
|---|---|
| Admin access protection | Dedicated admin account and a break-glass emergency-access account, both Global Administrator with MFA; break-glass password kept offline |
| Provisioning with Graph | `Connect-MgGraph` with delegated scopes, 8 users created from CSV, Department and Job Title set at creation |
| Group design (RBAC) | 4 security groups with the `GRP-*` naming convention, membership driven by the HR CSV |
| Least privilege | Help desk user gets **Helpdesk Administrator**, not Global or User Administrator |
| Control testing | Signed in as the help desk user: password reset allowed, user creation denied, guest invitation denied |
| Hardening | Found guest invitations open to everyone (tenant default) and restricted them to admin roles |
| Audit | Traced the role assignment in the audit log: actor, target user, role, time |
| Incident response (simulated) | Investigated password guessing and a single-factor sign-in in sign-in and audit logs, contained it (revoke sessions, password reset) and wrote an incident report |

## Tenant setup

| Item | Value |
|---|---|
| Tenant | "Zhelnova IAM Lab", Microsoft Entra ID Free |
| Admin account | `nzhelnova-admin` (Global Administrator, MFA), used for all changes |
| Break-glass account | `bg-admin` (Global Administrator, MFA), emergency use only |
| Tools | Microsoft Entra admin center, Microsoft Graph PowerShell SDK, PowerShell 5.1 |

```
Zhelnova IAM Lab
├── IT       John Smith, David Kim (Helpdesk Administrator), James Wilson
├── HR       Anna Lee, Sarah Brown
├── Finance  Maria Garcia, Michael Chen, Emily Davis
└── Groups   GRP-IT-Staff (3) · GRP-HR-Staff (2) · GRP-Finance-Staff (3) · GRP-All-Employees (8)
```

## What I built

### 1. Connect to Microsoft Graph as the admin account
```powershell
Connect-MgGraph -TenantId <tenant>.onmicrosoft.com -Scopes "User.ReadWrite.All","Group.ReadWrite.All","Directory.ReadWrite.All","RoleManagement.ReadWrite.Directory"
Get-MgContext | Format-List Account, TenantId, Scopes
```
![Graph connection](screenshots/01b-graph-connect.png)

### 2. Users from CSV
[`New-EntraUsers.ps1`](scripts/New-EntraUsers.ps1) creates 8 users from [`entra_users.csv`](scripts/entra_users.csv) with Department and Job Title set. The temporary password is typed at run time (not stored in the script) and must be changed at first sign-in.

![Bulk users](screenshots/03b-bulk-users-ps.png)
![Users by department](screenshots/03-users-departments.png)

### 3. Role-based groups
[`New-EntraGroups.ps1`](scripts/New-EntraGroups.ps1) creates the groups and adds members by the CSV Department column. I used the CSV rather than the Entra Department attribute, because my admin account also has Department = IT and would otherwise land in GRP-IT-Staff.

![Groups script output](screenshots/04b-groups-script-output.png)
![Groups in portal](screenshots/04-groups.png)

### 4. Least-privilege admin role
[`Set-HelpdeskRole.ps1`](scripts/Set-HelpdeskRole.ps1) assigns **Helpdesk Administrator** to David Kim at tenant scope.

![Role assignment](screenshots/05b-helpdesk-role-ps.png)
![Assigned roles](screenshots/05-helpdesk-role.png)
![Audit log](screenshots/05e-audit-role-assignment.png)

### 5. Testing the role as the help desk user
Signed in as David Kim in a private window:

| Test | Expected | Result |
|---|---|---|
| Reset password for Anna Lee (regular user) | Allowed | Allowed |
| Create a new user | Denied | Denied (option disabled) |
| Invite an external guest (after hardening) | Denied | Denied, "Insufficient privileges" |

![Reset OK](screenshots/05c-helpdesk-reset-ok.png)
![Create denied](screenshots/05d-helpdesk-create-denied.png)

### 6. Guest invitation hardening
During the test, David could still invite external users. The tenant default was the most open setting: anyone, including guests, could invite. I restricted invitations to admin roles and retested.

![Before](screenshots/05f-guest-invite-before.png)
![After](screenshots/05f-guest-invite-restricted.png)
![Invite denied](screenshots/05g-helpdesk-invite-denied.png)

### 7. Suspicious sign-in investigation (simulated)
I simulated password guessing against a test user from a second laptop on a mobile network: 4 wrong passwords, then the correct one. Then, as the analyst, I traced it in the logs, decided it was a confirmed compromise, contained it and verified the containment from the attacker's side.

| Finding | Detail |
|---|---|
| Detection | 4 failures (error 50126) and a success from a new mobile IP, ISP and city, linked by one Correlation ID |
| Key gap | Single-factor sign-in: MFA was not prompted, although the user had Authenticator registered (Security Defaults) |
| Scope | No other accounts from that IP; no persistence in the audit logs |
| Containment | Sessions revoked, password reset, old session and password tested as rejected |

Full report: [docs/incident-001-suspicious-signin.md](docs/incident-001-suspicious-signin.md)

![Sign-in failures](screenshots/05h-signin-failures.png)
![Containment](screenshots/05j-containment-audit.png)

## Findings
See [docs/findings.md](docs/findings.md): open guest invitations, UI vs back-end enforcement, Helpdesk Administrator as a high-privileged role, Entra Password Protection, and MFA not enforced by Security Defaults.

## Next stages
| Stage | Topic |
|---|---|
| 3 | MFA with Microsoft Authenticator, self-service password reset |
| 4 | Conditional Access policies (report-only, What If, then on), break-glass excluded |
| 5 | SAML single sign-on to a test app, assignment by group |
| 6 | PIM eligible role for the help desk user, access review, cloud Leaver with session revocation |

All screenshots have tenant IDs, object IDs, personal email addresses and temporary passwords blurred.
