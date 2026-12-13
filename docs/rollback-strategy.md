# Rollback Strategy

Before the CNAME swap, rollback is automatic because production is unchanged; the new version remains on the inactive environment and can be corrected.

After the swap, the pipeline reverses the CNAME swap if production smoke checks fail. The previous version remains on the former production environment.

## Failure cases
- **Dependency/test failure:** no deployment.
- **Artifact upload failure:** no environment update.
- **Environment health failure:** no CNAME swap.
- **Smoke failure before swap:** no traffic impact.
- **Smoke failure after swap:** reverse CNAME swap.
- **AWS API interruption:** verify swap state in Elastic Beanstalk; do not assume it succeeded. Use `rollback.sh` manually if needed.

## Limitations
- CNAME swap does not roll back database or external-service schema changes.
- Keep releases backward compatible for one deployment cycle.
- DNS caches and existing connections can temporarily route to the previous or new version.
