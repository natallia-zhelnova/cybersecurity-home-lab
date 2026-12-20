# Creates role-based security groups in Entra ID and fills them from entra_users.csv.
# Membership comes from the CSV Department column (not the Entra attribute),
# so admin accounts with Department = IT are not added by mistake.
# Requires: Connect-MgGraph -Scopes "User.ReadWrite.All","Group.ReadWrite.All"

$domain = "<yourtenant>.onmicrosoft.com"
$map = @{ "GRP-IT-Staff"="IT"; "GRP-HR-Staff"="HR"; "GRP-Finance-Staff"="Finance"; "GRP-All-Employees"="*" }
$staff = Import-Csv .\entra_users.csv

foreach ($name in $map.Keys) {
    $g = Get-MgGroup -Filter "displayName eq '$name'"
    if (-not $g) { $g = New-MgGroup -DisplayName $name -MailEnabled:$false -SecurityEnabled -MailNickname $name }
    $staff | Where-Object { $map[$name] -eq "*" -or $_.Department -eq $map[$name] } | ForEach-Object {
        $u = Get-MgUser -UserId "$($_.Username)@$domain"
        New-MgGroupMember -GroupId $g.Id -DirectoryObjectId $u.Id -ErrorAction SilentlyContinue
    }
}

Start-Sleep 10

# Verify: group, member count, member names
foreach ($name in $map.Keys | Sort-Object) {
    $g = Get-MgGroup -Filter "displayName eq '$name'"
    $m = Get-MgGroupMember -GroupId $g.Id -All | ForEach-Object { $_.AdditionalProperties.displayName }
    "{0,-20} ({1}): {2}" -f $name, $m.Count, ($m -join ", ")
}
