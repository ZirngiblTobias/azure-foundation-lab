# ADR 0003: Tag governance with Modify and Deny policies

- Status: Accepted
- Date: 2026-12-09
- Owner: TZ

## Context
All lab resources must carry the tags project, owner and env (see docs/conventions.md).
A pure "deny if tag is missing" policy would block resources that cannot be tagged at
creation time, e.g. VM extensions (`az vm extension set` has no `--tags` parameter),
which are needed for the Azure Monitor Agent.

## Decision
Two layers of built-in Azure Policy at resource group scope:
1. **Modify** – "Inherit a tag from the resource group if missing" for project, owner and env
   (three assignments, system-assigned managed identity).
2. **Deny** – "Require a tag and its value on resources" with env=lab.

Azure Policy evaluates Modify before Deny: missing tags are added automatically,
wrong values are rejected.

## Alternatives considered
- **Deny only:** blocks VM extensions and other untaggable child resources.
- **Audit only:** shows non-compliance but does not prevent it.
- **Custom initiative:** cleaner for many tags, but more effort than needed for three.

## Consequences
- Every resource in the lab ends up with consistent tags, including VM extensions.
- The Modify assignments need a managed identity with Contributor on the resource group,
  the role required by the built-in definition. This is broader than Tag Contributor;
  accepted for a single-user lab.
- New assignments can take up to 30 minutes to take effect.
- Evidence: creating a route table with env=prod fails with RequestDisallowedByPolicy;
  creating one without tags results in all three tags being inherited.