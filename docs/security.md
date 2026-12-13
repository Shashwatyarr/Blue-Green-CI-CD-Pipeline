# Security

## GitHub OIDC
The deploy workflow uses `id-token: write` and `aws-actions/configure-aws-credentials`. An AWS IAM role trusts the repository and production environment using GitHub OIDC. No permanent AWS access key is stored in GitHub.

Create the account-level IAM identity provider once, if it does not already
exist:

- Provider URL: `https://token.actions.githubusercontent.com`
- Audience: `sts.amazonaws.com`

This repository was created after GitHub's immutable OIDC subject rollout, so
its subject includes the GitHub owner and repository IDs. For the deploy role
trust relationship, use this exact `production` subject:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::<AWS_ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
        "token.actions.githubusercontent.com:sub": "repo:Shashwatyarr@183573465/Blue-Green-CI-CD-Pipeline@1495348727:environment:production"
      }
    }
  }]
}
```

The role's permissions should allow artifact upload only to
`arn:aws:s3:::<ARTIFACT_BUCKET>/releases/*`, and the required Elastic Beanstalk
create-version, update-environment, describe, and CNAME-swap actions only for
this application's environments where AWS supports resource-level scoping.
Use `iam:PassRole` only if a deployment action requires it, and then restrict
it to the exact Elastic Beanstalk service role. Never attach
`AdministratorAccess`. The CI deploy role is not the role for Terraform
infrastructure provisioning.

## Least privilege
Create a deployment role with only the required actions:
- `elasticbeanstalk:CreateApplicationVersion`
- `elasticbeanstalk:UpdateEnvironment`
- `elasticbeanstalk:DescribeEnvironments`
- `elasticbeanstalk:DescribeApplicationVersions`
- `elasticbeanstalk:DescribeEvents`
- `elasticbeanstalk:SwapEnvironmentCNAMEs`
- `s3:PutObject` and `s3:GetObject` on the artifact release objects, plus
  `s3:ListBucket` on the artifact bucket if required by the AWS API.

Restrict update and swap actions to this app's two environment ARNs, application
version creation to this app's application ARN, and S3 actions to the single
artifact bucket. `Describe*` operations may require `"Resource": "*"`. The
deployment workflow does not need `iam:PassRole`: Terraform configures roles on
the environments before deployments.

The instance profile uses AWS managed Web/Worker tier policies. Monitoring and deployment permissions are not granted to EC2 unnecessarily.

## Secrets and state
- No credentials are committed.
- `.env.example` contains no real secrets.
- Terraform state must use an encrypted S3 backend with DynamoDB locking.
- Artifact bucket is private, versioned, and AES-256 encrypted.
- Add AWS Secrets Manager or Parameter Store only for application secrets, and grant the EC2 role only the required secret ARN.
