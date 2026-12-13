const express = require('express');
const os = require('os');
const client = require('prom-client');

const app = express();
const port = process.env.PORT || 8080;
const version = process.env.APP_VERSION || '1.0.0';
const role = process.env.APP_ROLE || 'demo';
const region = process.env.AWS_REGION || 'local';

client.collectDefaultMetrics();
const httpRequests = new client.Counter({
  name: 'http_requests_total',
  help: 'Total HTTP requests',
  labelNames: ['method', 'route', 'status']
});
const httpDuration = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'HTTP request duration in seconds',
  labelNames: ['method', 'route', 'status']
});

app.use((req, res, next) => {
  const start = process.hrtime.bigint();
  res.on('finish', () => {
    const route = req.route?.path || req.path || 'unknown';
    const duration = Number(process.hrtime.bigint() - start) / 1e9;
    const labels = { method: req.method, route, status: String(res.statusCode) };
    httpRequests.inc(labels);
    httpDuration.observe(labels, duration);
  });
  next();
});

app.get('/', (req, res) => {
  const displayRole = role.charAt(0).toUpperCase() + role.slice(1);
  res.type('html').send(`<!doctype html>
<html><head><title>Blue-Green Production App</title>
<style>body{font-family:system-ui;background:#0f172a;color:white;display:grid;place-items:center;min-height:100vh;margin:0}.card{background:#172554;border:1px solid #334155;border-radius:16px;padding:48px;text-align:center;max-width:640px}.version{font-size:48px;color:#60a5fa}.role{color:#86efac}</style></head>
<body><main class="card"><h1>Blue-Green Production Application</h1><div class="version">${version}</div><h2 class="role">${displayRole}</h2><p>Healthy request served from ${os.hostname()}</p><p>Region: ${region}</p></main></body></html>`);
});

app.get('/health', (req, res) => res.status(200).json({
  status: 'healthy',
  version,
  role,
  hostname: os.hostname(),
  uptimeSeconds: Math.round(process.uptime()),
  timestamp: new Date().toISOString()
}));

app.get('/version', (req, res) => res.json({
  version,
  role,
  hostname: os.hostname(),
  region
}));

app.get('/metrics', async (req, res) => {
  res.set('Content-Type', client.register.contentType);
  res.send(await client.register.metrics());
});

app.use((req, res) => res.status(404).json({ status: 'not_found', path: req.path }));

if (require.main === module) {
  app.listen(port, '0.0.0.0', () => {
    console.log(`Blue-Green app ${version} listening on ${port} as ${role}`);
  });
}

module.exports = app;
