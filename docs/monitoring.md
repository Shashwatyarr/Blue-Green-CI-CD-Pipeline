# Monitoring

## Application metrics
The Express application exposes `/metrics` using `prom-client`. It includes HTTP request count, status code, route, and request-duration histograms plus Node/process defaults.

## Local monitoring
Run `docker compose -f monitoring/docker-compose.yml up --build`. Open:
- Prometheus: `http://localhost:9090`
- Grafana: `http://localhost:3000`
- Grafana credentials are local-only: `admin / local-only`

This is a demonstration. Do not expose Prometheus or Grafana directly to the internet.

## AWS monitoring
For AWS, CloudWatch supplies Elastic Beanstalk environment health, EC2 CPU/network, ALB target health and request metrics, and logs. Create alarms for 5xx rate, target unhealthy hosts, environment health degradation, and deployment rollback events.

## Security
Prometheus/Grafana should remain private or protected by a VPN/SSO in any shared environment. The application `/metrics` endpoint is application-internal in AWS; the ALB does not need a separate public metrics listener.
