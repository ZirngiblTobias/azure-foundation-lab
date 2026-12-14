# Runbook: Role assignment fails with PrincipalNotFound

| | |
|---|---|
| **Trigger** | `az role assignment create` fails with `PrincipalNotFound` right after creating a group, service principal or managed identity |
| **Affected** | RBAC automation, e.g. `scripts/06-rbac.sh` |
| **Owner** | TZ |

## Impact
Automation stops halfway: the Entra ID object exists, but the role assignment is missing.
Re-running a non-idempotent script can then create duplicate groups.

## Background
New objects in Microsoft Entra ID are replicated with a delay. Azure Resource Manager may not see
an object for some seconds to minutes after it was created, so the role assignment fails although
the object exists.

## Diagnosis
1. Check that the object exists in Entra ID:
   ```bash
   az ad group show --group grp-fdlab-readers --query "{name:displayName, id:id}" -o table
   ```
2. Check the timing: the error occurs within seconds of creating the object.
   If the object does not exist at all, this is a different problem (typo, wrong tenant).

## Resolution
- Wait 30–60 seconds and retry the role assignment.
- Pass the object ID and principal type explicitly, which avoids an extra directory lookup:
  ```bash
  az role assignment create --assignee-object-id <object-id> --assignee-principal-type Group \
    --role "Reader" --scope <resource-group-id>
  ```

## Verification
```bash
az role assignment list -g rg-fdlab-lab-sdc --query "[].{principal:principalName, role:roleDefinitionName}" -o table
```

## Prevention
- RBAC scripts are idempotent: they reuse an existing group instead of creating a new one,
  wait after creating a group, and always pass `--assignee-object-id` and
  `--assignee-principal-type` (see `scripts/06-rbac.sh`).
- For larger automation: retry with backoff instead of a fixed wait.

## Evidence
Occurred during the initial build of this lab; fixed in `scripts/06-rbac.sh`.