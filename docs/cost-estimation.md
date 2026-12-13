# Cost Estimation

Approximate US East (N. Virginia), before discounts and tax:

| Resource | Approximate idle cost |
|---|---:|
| Two ALBs used by Elastic Beanstalk environments | $35-$45/month each |
| Two `t3.micro` instances | $7-$10/month each |
| S3 artifacts | Usually under $1/month for small releases |
| CloudWatch logs | Variable; retention and log volume determine cost |
| NAT Gateway | Not used |
| Prometheus/Grafana locally | No AWS charge |

The expected learning/demo setup can cost roughly $80-$130/month. Both environments and load balancers incur charges even when idle.

To reduce cost:
- use one instance per environment;
- deploy in one region;
- delete the demo after the exercise;
- set CloudWatch log retention;
- remove old S3 versions with lifecycle rules;
- stop using custom domains where unnecessary.
