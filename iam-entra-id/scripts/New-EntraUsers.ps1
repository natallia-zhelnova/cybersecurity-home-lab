# Creates Entra ID users from entra_users.csv (Joiner, bulk).
# The temporary password is typed at run time (never stored in the script)
# and must be changed at first sign-in.
# Requires: Connect-MgGraph -Scopes "User.ReadWrite.All"

$domain  = "<yourtenant>.onmicrosoft.com"
$tempPwd = Read-Host "Temporary password"

Import-Csv .\entra_users.csv | ForEach-Object {
    $params = @{
        DisplayName       = "$($_.FirstName) $($_.LastName)"
        GivenName         = $_.FirstName
        Surname           = $_.LastName
        UserPrincipalName = "$($_.Username)@$domain"
        MailNickname      = $_.Username
        Department        = $_.Department
        JobTitle          = $_.Title
        UsageLocation     = "US"
        AccountEnabled    = $true
        PasswordProfile   = @{ Password = $tempPwd; ForceChangePasswordNextSignIn = $true }
    }
    New-MgUser @params | Select-Object DisplayName, UserPrincipalName
}

# Verify: users by department
Get-MgUser -All -Property DisplayName,Department,JobTitle |
    Sort-Object Department | Format-Table DisplayName, Department, JobTitle
