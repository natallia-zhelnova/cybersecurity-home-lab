# Findings

Things I found while building and testing the tenant, beyond what the lab guide planned.

| # | Finding | Risk | What I did | Evidence |
|---|---|---|---|---|
| 1 | Guest invitations were open to everyone: "Anyone in the organization can invite guest users including guests and non-admins" (tenant default) | Any user, or even an existing guest, could give an outsider access to the tenant without a request or an owner | Changed to "Only users assigned to specific admin roles can invite guest users", then retested as the help desk user | `05f-guest-invite-before.png`, `05f-guest-invite-restricted.png`, `05g-helpdesk-invite-denied.png` |
| 2 | After the change, the **Invite external user** option was still visible to a non-admin, but sending the invitation failed with "Insufficient privileges" | A control can look open in the UI while it works on the back end, or the reverse | Verified the control by testing the action, not by reading the UI | `05g-helpdesk-invite-denied.png` |
| 3 | The portal flags Helpdesk Administrator as a **high privileged** role | A role that can reset passwords can take over accounts, so a standing assignment is a risk | Kept the assignment for the test; moving it to an eligible (just-in-time) assignment in PIM is planned for the P2 stage | `05-helpdesk-role.png` |
| 4 | Entra Password Protection rejected a common password at first sign-in (error 120018) | Shows the global banned password list works on Entra ID Free and can't be turned off | Set a long passphrase instead | Not captured (password screen) |
| 5 | Web sign-in picked up the wrong cached account (from another organization's tenant), which signed in but had no access | Example of authentication succeeding while authorization fails | Used separate InPrivate windows per account; ran all admin work as the dedicated admin account so audit logs show a clear actor | — |
| 6 | A user with Microsoft Authenticator registered signed in with a password only, from a new mobile IP and device after 4 failed attempts; MFA was not prompted (Security Defaults) | A guessed password alone gave full access to the account | Revoked sessions and reset the password; recommended a Conditional Access policy requiring MFA for all users | `05h`, `05i`, [incident report](incident-001-suspicious-signin.md) |

## Lessons

- Change one setting, then test the exact action it should block, as a non-admin user.
- Keep a dedicated admin account for changes. Audit logs record who made each change, and a personal account in the log blurs that.
- A break-glass account is excluded from daily use and its password is stored offline, not in a browser.
