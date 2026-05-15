# Module: access-control

Implements NIST controls AC-2, AC-3, AC-5, AC-6, IA-2, and IA-5 via Azure AD groups, Azure RBAC role assignments, and Entra ID Conditional Access policies.

---

## Resources

### `azuread_group.nist_admins`

Creates a security-enabled Azure AD group named `NIST-Admins-<environment>`. Members of this group receive elevated RBAC rights at the subscription scope. Populate via the `admin_group_members` variable (list of Azure AD object IDs).

### `azuread_group.nist_readonly`

Creates a security-enabled Azure AD group named `NIST-ReadOnly-<environment>`. Members receive read-only access to the subscription, enforcing least privilege for non-administrative users. Populate via the `readonly_group_members` variable.

---

### `azurerm_role_assignment.admin_contributor`

Assigns the built-in **Contributor** role to `nist_admins` at subscription scope. Contributor grants full create/update/delete rights over Azure resources but explicitly excludes the ability to manage role assignments — intentionally stopping short of Owner to enforce least privilege (NIST AC-6).

### `azurerm_role_assignment.readonly_reader`

Assigns the built-in **Reader** role to `nist_readonly` at subscription scope. Reader grants view-only access across all resource types with no ability to make changes.

### `azurerm_role_assignment.admin_security`

Assigns the built-in **Security Admin** role to `nist_admins` at subscription scope. This grants the admin group the ability to manage Microsoft Defender for Cloud security policies, dismiss alerts, and apply security recommendations without requiring Owner-level rights.

---

### `azuread_conditional_access_policy.require_mfa`

Creates an Entra ID Conditional Access policy named `NIST-RequireMFA-AllUsers-<environment>` that requires multi-factor authentication for **all users** accessing **all applications** from **any location or client type**. Enforces NIST IA-2 (identification and authentication). Requires Azure AD Premium P1 or P2. Add break-glass account object IDs to `excluded_users` to prevent lockout.

### `azuread_conditional_access_policy.block_legacy_auth`

Creates a Conditional Access policy named `NIST-BlockLegacyAuth-<environment>` that blocks all sign-in attempts using legacy authentication protocols (Exchange ActiveSync and other non-modern clients). Legacy auth clients cannot satisfy MFA challenges and are a common initial-access vector; blocking them is a foundational hardening step aligned with NIST IA-5.

### `azuread_conditional_access_policy.require_compliant_device_admins`

Creates a Conditional Access policy named `NIST-RequireCompliantDevice-Admins-<environment>` scoped to the `nist_admins` group. Grants access only when the sign-in originates from a device that is either **Intune-compliant** or **hybrid Azure AD joined**. This limits the blast radius if admin credentials are compromised on an unmanaged machine, supporting NIST AC-3 and AC-5.

---

## Outputs

| Name | Description |
|---|---|
| `admin_group_object_id` | Object ID of the `nist_admins` Azure AD group |
| `readonly_group_object_id` | Object ID of the `nist_readonly` Azure AD group |

## Variables

| Name | Type | Description |
|---|---|---|
| `subscription_id` | `string` | Azure subscription ID — used as the RBAC assignment scope |
| `environment` | `string` | Environment suffix appended to all resource display names (e.g. `dev`, `prod`) |
| `resource_group_name` | `string` | Resource group name (passed in; not directly used by this module) |
| `location` | `string` | Azure region (passed in; not directly used by this module) |
| `tags` | `map(string)` | Tags to propagate to resources (passed in; not directly used by this module) |
| `admin_group_members` | `list(string)` | Azure AD object IDs to add to the admin group. Defaults to `[]` |
| `readonly_group_members` | `list(string)` | Azure AD object IDs to add to the read-only group. Defaults to `[]` |
