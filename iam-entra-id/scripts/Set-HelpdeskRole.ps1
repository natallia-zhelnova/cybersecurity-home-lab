# Assigns the built-in Helpdesk Administrator role to the help desk user (least privilege)
# and prints the user's directory roles to confirm.
# Requires: Connect-MgGraph -Scopes "RoleManagement.ReadWrite.Directory","User.Read.All"

$domain = "<yourtenant>.onmicrosoft.com"
$role = Get-MgRoleManagementDirectoryRoleDefinition -Filter "displayName eq 'Helpdesk Administrator'"
$u    = Get-MgUser -UserId "dkim@$domain"

New-MgRoleManagementDirectoryRoleAssignment -PrincipalId $u.Id -RoleDefinitionId $role.Id -DirectoryScopeId "/"

Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$($u.Id)'" |
    ForEach-Object { (Get-MgRoleManagementDirectoryRoleDefinition -UnifiedRoleDefinitionId $_.RoleDefinitionId).DisplayName }
