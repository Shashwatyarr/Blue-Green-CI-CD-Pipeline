# Blue-Green CI/CD Production App

A cost-conscious AWS Elastic Beanstalk blue-green deployment project built from and improved beyond the existing Node.js/Elastic Beanstalk repository.

## What was implemented
- Express application with `/`, `/health`, `/version`, `/metrics`.
- Prometheus metrics for request count, status, route, latency, and process health.
- Two Terraform-managed Elastic Beanstalk environments: Blue and Green.
- Private, encrypted, versioned S3 artifact storage.
- GitHub Actions CI, deployment, and Terraform workflows.
- GitHub OIDC deployment authentication.
- Automated inactive-environment validation and post-swap rollback.
- Docker Compose Prometheus/Grafana demonstration.
- Interview-focused architecture and operational documentation.

## Architecture

```mermaid
flowchart LR
  Dev[Developer] --> CI[GitHub Actions CI]
  CI --> OIDC[GitHub OIDC]
  OIDC --> S3[Private S3 Artifacts]
  S3 --> EB[Elastic Beanstalk Application Version]
  EB --> Inactive[Inactive Green or Blue Environment]
  Inactive --> Smoke[Health and Version Checks]
  Smoke --> Swap[CNAME Swap]
  Swap --> Blue[Blue Environment]
  Swap --> Green[Green Environment]
  Blue --> CW[CloudWatch]
  Green --> CW
  Metrics[/Prometheus /metrics endpoint/] --> Prom[Prometheus]
  Prom --> Graf[Grafana]
```

## Project layout

```text
application/                 Express app, tests, Dockerfile
infrastructure/terraform/    AWS infrastructure
.github/workflows/           CI, deployment, Terraform
scripts/                     Package, deploy, rollback
monitoring/                  Prometheus and Grafana
docs/                        Interview and operations documentation
```

## Step-by-step: run locally on Windows

These steps run the application on your computer only. They do not create AWS
resources or incur AWS charges.

### 1. Open PowerShell in the project folder

```powershell
cd "C:\Users\Shashwat Srivastava\OneDrive\Desktop\Blue-Green-CI-CD-Production-App"
```

### 2. Install application dependencies

```powershell
cd application
npm ci
```

Requires Node.js 18 or newer. `npm ci` installs the exact dependencies recorded
in `application\package-lock.json`.

### 3. Run checks

```powershell
npm run lint
npm test
```

Both commands should finish successfully before starting the server.

### 4. Start the web application

```powershell
npm start
```

Keep this PowerShell window open while using the app. In your browser, visit:

- Home: `http://localhost:8080/`
- Health check: `http://localhost:8080/health`
- Release information: `http://localhost:8080/version`
- Prometheus metrics: `http://localhost:8080/metrics`

To stop the app, focus the PowerShell window and press **Ctrl+C**.

### 5. Optional: run Prometheus and Grafana with Docker

Install and start Docker Desktop first, then open a **second** PowerShell window
at the project root and run:

```powershell
cd "C:\Users\Shashwat Srivastava\OneDrive\Desktop\Blue-Green-CI-CD-Production-App"
docker compose -f monitoring/docker-compose.yml up --build
```

This Compose setup starts its own app container, so you can stop the app started
in step 4 if port `8080` is already occupied. Open:

- Prometheus: `http://localhost:9090`
- Grafana: `http://localhost:3000` (local demo login: `admin` / `local-only`)

Stop the monitoring containers with **Ctrl+C** in that second window. To remove
the stopped containers, run `docker compose -f monitoring/docker-compose.yml down`
from the project root.

### 6. Optional: validate Terraform without creating AWS resources

Open another PowerShell window and run:

```powershell
cd "C:\Users\Shashwat Srivastava\OneDrive\Desktop\Blue-Green-CI-CD-Production-App\infrastructure\terraform"
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
```

These commands format-check, initialize local validation, and validate syntax.
Do not run `terraform apply` or `terraform destroy` as part of local testing.

## Step-by-step: deploy to AWS (optional, billable)

**This is not a local run.** Terraform creates two load-balanced Elastic
Beanstalk environments, EC2 instances, load balancers, IAM roles, and an S3
bucket. These can cost roughly **$80-$130/month** while running. Nothing has
been created in AWS by this project setup. Continue only if you intend to
provision billable resources in your own AWS account.

### 1. Install tools and configure AWS CLI credentials

Install AWS CLI, Terraform, and Git. If your AWS administrator has issued you
an IAM user's access key and secret key, configure them locally in PowerShell:

```powershell
aws configure --profile bluegreen
```

Enter the values at the prompts:

- AWS Access Key ID: your IAM access key
- AWS Secret Access Key: its matching secret
- Default region name: `us-east-1`
- Default output format: `json`

Then select that profile and verify the identity:

```powershell
$env:AWS_PROFILE = "bluegreen"
aws sts get-caller-identity
```

Confirm the returned AWS account is the one you intend to use. Never paste
access keys or secret keys into chat, source files, or GitHub variables. If your
organization does not issue IAM user access keys, use its approved sign-in
method instead; `aws configure` cannot create credentials for you.

### 2. Check the Elastic Beanstalk platform

From the project root:

```powershell
aws elasticbeanstalk list-available-solution-stacks --region us-east-1
```

The default Terraform platform is `64bit Amazon Linux 2023 v6.12.7 running
Node.js 22` (verified available in `us-east-1`). If it is unavailable in your chosen region, change
`solution_stack_name` in `infrastructure\terraform\variables.tf` to an exact
available stack name before planning.

### 3. Review and provision the AWS infrastructure

```powershell
cd "C:\Users\Shashwat Srivastava\OneDrive\Desktop\Blue-Green-CI-CD-Production-App\infrastructure\terraform"
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
```

Read the plan and confirm the account, region, resource names, and cost before
applying. To create the resources, explicitly run:

```powershell
terraform apply tfplan
```

Terraform state is local in this setup; keep the directory and state file
private and backed up. Do not commit the state file. Do not run the GitHub
Terraform workflow until remote state and a separate infrastructure OIDC role
have been configured.

Wait until both Elastic Beanstalk environments report `Ready` and health
`Green`. Get names and bucket from Terraform:

```powershell
terraform output
```

### 4. Push this project to your GitHub repository

Create an empty GitHub repository, then from the project root run (replace the
URL with your repository):

```powershell
cd "C:\Users\Shashwat Srivastava\OneDrive\Desktop\Blue-Green-CI-CD-Production-App"
git init
git add .
git commit -m "Add blue-green deployment project"
git branch -M main
git remote add origin https://github.com/OWNER/REPOSITORY.git
git push -u origin main
```

### 5. Configure GitHub OIDC in AWS

In AWS IAM, add the GitHub OIDC identity provider if it does not already exist:

- Provider URL: `https://token.actions.githubusercontent.com`
- Audience: `sts.amazonaws.com`

Create an IAM role for web identity using that provider. Restrict its trust
policy to your repository and the `production` GitHub Environment; use the
trust-policy example and permissions guidance in [docs/security.md](docs/security.md).
The role needs deployment permissions for this project's EB application and
artifact bucket only; do not attach AdministratorAccess.

In GitHub, create **Settings → Environments → New environment** named
`production`. Configure required reviewers if desired. Set the following
**repository variables** under **Settings → Secrets and variables → Actions →
Variables** (not secrets):

| Variable | Initial value |
|---|---|
| `AWS_REGION` | Same region used for Terraform |
| `AWS_DEPLOY_ROLE_ARN` | ARN of the OIDC deployment role |
| `ARTIFACT_BUCKET` | Terraform output `artifact_bucket` |
| `EB_APPLICATION_NAME` | Terraform output `application_name` |
| `BLUE_ENVIRONMENT` | Terraform output `blue_environment_name` |
| `GREEN_ENVIRONMENT` | Terraform output `green_environment_name` |
| `PRODUCTION_ENVIRONMENT` | Blue environment name |
| `INACTIVE_ENVIRONMENT` | Green environment name |

### 6. Run the first deployment

In GitHub, open **Actions → Deploy → Run workflow**, select the `main` branch,
and start the workflow. Approve it in the `production` environment if reviewer
approval is enabled.

The workflow tests and packages the app, uploads the commit-specific ZIP to
S3, deploys to Green, checks `/health` and `/version`, and swaps CNAMEs only
after the inactive environment is healthy. Check **Actions** for job logs and
the Elastic Beanstalk console for environment health.

### 7. Check the live deployment

After the workflow succeeds, get the current production URL from the EB console
or run:

```powershell
aws elasticbeanstalk describe-environments --environment-names <GREEN_ENVIRONMENT> --region us-east-1
```

Open the reported CNAME with `/health` and `/version`, for example
`http://<CNAME>/version`. The returned `version` should start with the deployed
Git commit SHA; a workflow run ID and attempt number are appended to keep
Elastic Beanstalk version labels unique on retries.

### 8. Prepare the next release

After a successful swap, Green owns the production CNAME and Blue is inactive.
Before the next run, edit the GitHub repository variables:

- `PRODUCTION_ENVIRONMENT` = Green environment name
- `INACTIVE_ENVIRONMENT` = Blue environment name

Run **Actions → Deploy → Run workflow** again. Update those two values after
each successful release so the workflow never deploys to the active environment.

### 9. Stop AWS charges when finished

Elastic Beanstalk environments and load balancers continue to incur charges
while idle. When you no longer need this demo, review the resources and costs,
then remove them from the Terraform directory:

```powershell
terraform plan -destroy
```

Only if the destroy plan lists exactly this demo's resources and you intend to
delete them, run `terraform destroy`. This permanently removes the environments
and their supporting resources.

## Deployment behavior

The deploy workflow packages the app, uploads it to S3, creates an EB application version, updates only the inactive environment, waits for health, runs smoke tests, and swaps CNAMEs. A failure after swapping triggers the reverse swap. The previous version remains deployed and is not destroyed.

This is CNAME-based switching, not mathematically zero downtime. DNS propagation and connection draining can take time.

## Documentation
- [Repository audit](docs/repository-audit.md)
- [Architecture](docs/architecture.md)
- [Deployment flow](docs/deployment-flow.md)
- [Rollback strategy](docs/rollback-strategy.md)
- [Monitoring](docs/monitoring.md)
- [Security](docs/security.md)
- [Cost estimation](docs/cost-estimation.md)
