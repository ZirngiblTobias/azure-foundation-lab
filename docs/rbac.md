# Access model (RBAC)

All role assignments are made to **groups**, never to individual users, and only on the
resource group scope `rg-fdlab-lab-sdc`. No one gets Owner or Contributor on the subscription.
The assignments are created by `scripts/06-rbac.sh`.

| Group | Role | Scope | Purpose |
|---|---|---|---|
| grp-fdlab-readers | Reader | rg-fdlab-lab-sdc | Read-only insight for audits and reviews; cannot change anything. |
| grp-fdlab-operators | Virtual Machine Contributor | rg-fdlab-lab-sdc | Operate VMs (start, stop, resize, extensions); cannot change network or permissions. |
| grp-fdlab-netadmins | Network Contributor | rg-fdlab-lab-sdc | Manage VNet, subnets and NSGs; cannot touch VMs or permissions. |

## Design principles

- **Least privilege:** each group gets the smallest built-in role that covers its task.
- **Separation of duties:** network changes and VM operations are split, so a single
  account cannot open a port and deploy a workload behind it.
- **Group-based access:** membership changes do not require new role assignments,
  and access reviews only need to look at three groups.
- **Narrow scope:** roles are assigned on the resource group, not the subscription.

## What no group can do

- Assign roles or change permissions (requires Owner or User Access Administrator).
- Change policy assignments (the allowed-locations policy stays in place).
- Delete the resource group.

## Verify

    az role assignment list -g rg-fdlab-lab-sdc \
      --query "[].{Principal:principalName, Role:roleDefinitionName}" --output table

## Known issue

`PrincipalNotFound` right after creating a group is caused by directory replication delay.
The script sets `--assignee-principal-type Group` and waits 30 seconds after creating a group;
it is safe to re-run.