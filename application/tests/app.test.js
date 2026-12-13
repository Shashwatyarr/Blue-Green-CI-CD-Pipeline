const test = require('node:test');
const assert = require('node:assert/strict');

process.env.APP_VERSION = 'test-version';
process.env.APP_ROLE = 'blue';
const app = require('../src/app');
const http = require('node:http');

function request(path) {
  return new Promise((resolve, reject) => {
    const server = app.listen(0, '127.0.0.1', () => {
      const address = server.address();
      http.get({ host: '127.0.0.1', port: address.port, path }, response => {
        let body = '';
        response.on('data', chunk => { body += chunk; });
        response.on('end', () => {
          server.close();
          resolve({ status: response.statusCode, body, headers: response.headers });
        });
      }).on('error', error => {
        server.close();
        reject(error);
      });
    });
  });
}

test('home page identifies the application version', async () => {
  const result = await request('/');
  assert.equal(result.status, 200);
  assert.match(result.body, /test-version/);
});

test('health endpoint returns healthy', async () => {
  const result = await request('/health');
  assert.equal(result.status, 200);
  assert.equal(JSON.parse(result.body).status, 'healthy');
});

test('version endpoint returns configured role', async () => {
  const result = await request('/version');
  assert.equal(result.status, 200);
  const payload = JSON.parse(result.body);
  assert.equal(payload.version, 'test-version');
  assert.equal(payload.role, 'blue');
});

test('metrics endpoint exposes Prometheus data', async () => {
  const result = await request('/metrics');
  assert.equal(result.status, 200);
  assert.match(result.body, /http_requests_total/);
});
