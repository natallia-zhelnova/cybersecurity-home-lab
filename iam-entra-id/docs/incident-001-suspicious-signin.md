# Incident Report 001: Suspicious Sign-in (Simulated)

| | |
|---|---|
| **Environment** | Personal Microsoft Entra ID lab tenant ("Zhelnova IAM Lab", Entra ID Free), test users only |
| **Date** | 12/24/2026 (all times Pacific) |
| **Affected account** | Anna Lee, HR Manager (test user), no admin roles |
| **Type** | Password guessing against one account, followed by a successful single-factor sign-in |
| **Decision** | Confirmed compromise (simulated) |
| **Analyst** | Natallia Zhelnova, acting as SOC / IAM analyst with a dedicated admin account |

> This was a planned exercise in my own lab. I played both the "attacker" (a second laptop on a mobile network) and the analyst. No real users or systems were involved.

## Summary

An account was targeted with 4 wrong passwords from an unfamiliar mobile IP, and the fifth attempt succeeded. The sign-in used only a password: MFA was not prompted, even though the user had Microsoft Authenticator registered. I traced the activity in the sign-in and audit logs, confirmed no persistence, revoked all sessions, reset the password and verified that the attacker's session and the old password no longer worked.

## Timeline (PT, 12/24/2026)

| Time | Event | Source |
|---|---|---|
| 7:12 PM | Admin reset the test user's password (lab setup) | Audit logs |
| 7:15 PM | User changed the temporary password | Audit logs |
| 7:17–7:18 PM | User registered Microsoft Authenticator | Audit logs |
| 7:18–7:29 PM | Normal sign-ins from the home ISP, Chatsworth; MFA not prompted | Sign-in logs |
| 8:13:36 PM | Failed sign-in 1, error 50126 (invalid username or password) | Sign-in logs |
| 8:15:41 PM | Failed sign-in 2, error 50126 | Sign-in logs |
| 8:16:21 PM | Failed sign-in 3, error 50126 | Sign-in logs |
| 8:16:37 PM | Failed sign-in 4, error 50126 | Sign-in logs |
| 8:17:39 PM | Interrupted ("Stay signed in?" prompt), same request as the next event | Sign-in logs |
| **8:17:55 PM** | **Successful sign-in, single-factor authentication, MFA not prompted** | Sign-in logs |
| 8:46:45 PM | All sessions revoked (`StsRefreshTokenValidFrom` updated) | Audit logs |
| 8:47:41 PM | Password reset by admin | Audit logs |
| 8:52 PM | Verified on the attacker laptop: session asked for the password again, old password rejected | Manual test |

Sign-in events appeared in the portal with a 5–15 minute delay.

## Evidence

| Field | Suspicious sign-in (8:17:55 PM) | Normal sign-ins (7:18–7:29 PM) |
|---|---|---|
| Status | Success | Success |
| Authentication requirement | Single-factor authentication | MFA not prompted |
| IP / network | IPv6, AT&T mobile (ASN 7018) | Home ISP (IPv4) |
| Location | Los Angeles, CA | Chatsworth, CA |
| Device | Edge 159, Windows 10, not compliant, not managed | Home computer |
| Application | My Apps | My Apps |
| Conditional Access | Not applied | Not applied |

- The 4 failures show error **50126**, failure reason "Error validating credentials due to invalid username or password", authentication method Password, Succeeded: No.
- A failed attempt (8:16:37 PM) and the successful sign-in (8:17:55 PM) share the same **Correlation ID**, which ties the failures and the success to one browser session.
- Filtering the sign-in logs by the attacker IP returned only this user.

Screenshots (IP addresses, domain and user IDs blurred):

![Sign-in failures](../screenshots/05h-signin-failures.png)
![Suspicious sign-in details](../screenshots/05i-signin-details.png)

## Analysis and decision

| Question | Finding |
|---|---|
| Who | One test user, no admin roles, 2 groups |
| When | Failures 8:13–8:16 PM, success 8:17:55 PM |
| From where | New network, ISP and city compared with this user's normal sign-ins |
| What | My Apps portal from an unmanaged Windows device |
| Password guessed? MFA? | Yes, after 4 wrong passwords. Single-factor, MFA not prompted |
| Activity after sign-in | None found: no password change, no new MFA method, no group change, no app consent in the audit logs after 8:17 PM |
| Other accounts | None from this IP: password guessing against one account, not a password spray |

**Decision: confirmed compromise (simulated).**
1. 4 failed passwords followed by a success from the same IP in the same session.
2. Unfamiliar IP, ISP, city and an unmanaged device compared with the user's normal sign-ins.
3. Password-only sign-in: no second factor stopped the attacker.

## Containment

| Time | Action | Result |
|---|---|---|
| 8:46 PM | Revoke sessions | Refresh tokens issued before this time are invalid |
| 8:47 PM | Reset password (temporary password to be given to the user by phone) | Old password no longer valid |
| — | Reviewed authentication methods | Only the user's own Authenticator; nothing to remove |
| 8:52 PM | Retested from the attacker laptop | Session asked for the password again; old password rejected |

Evidence was exported to CSV before any change. The account was **not disabled**: access was already contained, no persistence was found and the user was reachable. I would disable it if the attacker were still active or the user could not be contacted.

![Containment in audit logs](../screenshots/05j-containment-audit.png)
![Old password denied](../screenshots/05k-old-password-denied.png)

## Communication

- **User:** plain-language message: what happened, what was done, call IT for the new temporary password, never reuse the old password on any site.
- **SOC lead:** summary, key facts, decision, containment, open items.

## Impact

No persistence and no changes to the account after the sign-in. The account has no admin roles. This lab tenant has no mailbox or file data, so there was nothing further to access.

## Recommendations

1. **Require MFA for all users with Conditional Access.** Security Defaults did not prompt this user for MFA, even from a new IP and device after a series of failures.
2. **Restrict sign-ins from unexpected locations** with a named-location Conditional Access policy where the business allows it.
3. **Risk-based policies (Entra ID P2):** sign-in risk and user risk policies would flag this pattern automatically.
4. **Alert on repeated failures** for one account (error 50126) in a SIEM.
5. **Keep logs longer than 7 days:** export sign-in and audit logs to a SIEM or Log Analytics.

## What I learned

- A registered MFA method does not mean MFA is enforced. Security Defaults decides when to ask, and for a regular user it did not ask here.
- Check the test setup before simulating: my first attempt came from the home IP because the phone hotspot was sharing the home Wi-Fi, so the key indicator was missing.
- Save evidence first, then contain, then verify by testing the attacker's side, not only by reading the portal.
- The Correlation ID is a quick way to link failed and successful attempts to one session.
