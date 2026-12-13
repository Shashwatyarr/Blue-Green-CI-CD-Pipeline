# Deployment Flow

1. CI installs dependencies and runs lint, tests, npm audit, Docker build, and package build.
2. GitHub Actions authenticates to AWS using an OIDC trust relationship.
3. The artifact is uploaded to S3 using the immutable Git commit SHA as the key. Its Elastic Beanstalk version label includes the commit SHA, workflow run ID, and attempt number so retries do not collide with an already-created version.
4. Elastic Beanstalk creates or reuses the application version.
5. The workflow deploys that version only to the environment selected as inactive.
6. It waits for EB environment update and enhanced health.
7. `/health` and `/version` smoke tests run against the inactive environment CNAME.
8. Only after validation, `swap-environment-cnames` moves production traffic.
9. A second `/health` and `/version` check validates production.
10. If post-swap validation fails, the script immediately performs the reverse swap.

The old production environment retains the previous version and is not destroyed. DNS propagation and existing connections can delay complete traffic convergence, so the system is not mathematically zero downtime.
