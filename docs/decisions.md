# Architecture Decisions


## Checkov policy exceptions

The Terraform Checkov scan currently passes with zero failed checks.
Some Azure policies are explicitly excluded in the root `.checkov.yaml`
because this is a cost-conscious demonstration environment.

The exceptions cover:
- Basic service tiers and low-cost storage replication
- Public ingress and connectivity required by the demo architecture
- Deferred private endpoints, private DNS, and diagnostic logging
- Flex Consumption scale-to-zero and free-tier monitoring choices
- Deferred production controls such as customer-managed keys,
  extended auditing, and additional vulnerability assessment

These exclusions are not equivalent to security remediation.
They must be reviewed before production deployment. The `.checkov.yaml`
file records the individual rule IDs and reasons.
