# Repository Audit

## Existing repository findings

- Language: Node.js/Express, with separate `app-v1` and `app-v2` directories.
- Terraform created one Elastic Beanstalk application, a private S3 bucket, EC2 instance profile roles, and Blue/Green load-balanced environments.
- Blue and Green used `t3.micro`, enhanced health reporting, and Node.js 2023 platforms.
- PowerShell and Bash scripts existed for packaging and CNAME swapping.
- The source repository contained local Terraform state and ZIP artifacts. State and credentials must not be reused.

## Reusable components
- AWS provider and Elastic Beanstalk pattern.
- IAM role and instance-profile pattern.
- Blue/Green environment structure.
- Application endpoints and environment naming.
- S3 private-bucket pattern.

## Problems and improvements
- Terraform state was local and state files were present.
- Fixed platform versions and application names reduced portability.
- Basic `/` health check did not validate application health sufficiently.
- No tests, metrics, CI workflow, OIDC, or automatic validation/rollback.
- IAM deployment permissions were not isolated from instance permissions.
- S3 artifacts lacked explicit encryption and versioning in the source.
- Both application copies duplicated the same code instead of passing version/role by environment variables.

## Final decision
The new project reuses the Node.js/Elastic Beanstalk/S3/IAM design but introduces a single reusable application, environment-aware configuration, a reusable Terraform environment module, GitHub OIDC, Prometheus metrics, and an automated swap/rollback script.
