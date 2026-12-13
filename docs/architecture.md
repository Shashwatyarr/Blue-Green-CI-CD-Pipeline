# Architecture

## Components
- GitHub Actions builds, tests, packages, and deploys.
- AWS IAM OIDC authorizes the deployment role without access keys.
- S3 stores immutable versioned ZIP artifacts.
- Elastic Beanstalk creates each load-balanced Blue/Green environment and EC2 instances.
- EC2 application instances expose `/health`, `/version`, and `/metrics`.
- CloudWatch collects EB/EC2/ALB logs and metrics.
- Local Docker Compose runs Prometheus and Grafana for demonstration only.

```mermaid
flowchart LR
  Dev[Developer] --> GH[GitHub Actions]
  GH -->|OIDC| IAM[IAM Deployment Role]
  IAM --> S3[Versioned S3 Artifacts]
  S3 --> EBV[Elastic Beanstalk Version]
  EBV --> Green[Inactive Green Environment]
  Green --> ALB[Application Load Balancer]
  ALB -->|CNAME swap| Blue[Production Blue Environment]
  Blue --> EC2[EC2 Instances]
  Green --> EC2G[EC2 Instances]
  EC2 --> CW[CloudWatch]
  EC2G --> Metrics[/metrics]
  Metrics --> Prom[Prometheus]
  Prom --> Graf[Grafana]
```

## Failure behavior
- A build/test failure stops before AWS authentication or deployment.
- An inactive-environment health failure prevents CNAME swap.
- A post-swap smoke failure swaps CNAMEs back.
- Infrastructure approval is enforced through the production GitHub Environment.
- CloudWatch alarms and S3 lifecycle policies should be added before a real production launch.
