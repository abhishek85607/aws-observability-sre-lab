const express = require('express');
const os = require('os');
const { Pool } = require('pg');
const client = require('prom-client');

const app = express();
const PORT = process.env.PORT || 3000;
const SERVICE = 'api-service';

// --- Prometheus Registry & Metrics ---
const register = new client.Registry();
client.collectDefaultMetrics({ register, prefix: 'api_' });

const httpRequestsTotal = new client.Counter({
    name: 'http_requests_total',
    help: 'Total number of HTTP requests',
    labelNames: ['service', 'method', 'route', 'status'],
    registers: [register]
});

const httpRequestDuration = new client.Histogram({
    name: 'http_request_duration_seconds',
    help: 'HTTP request latency in seconds',
    labelNames: ['service', 'method', 'route', 'status'],
    buckets: [0.05, 0.1, 0.25, 0.5, 1, 2, 5],
    registers: [register]
});

// --- Postgres Pool ---
const pool = new Pool({
    host: process.env.DB_host || 'postgres',
    port: Number(process.env.DB_port || 5432),
    database: process.env.DB_NAME || 'appdb',
    user: process.env.DB_USER || 'dbadmin',
    password: process.env.DB_PASSWORD || 'StrongPass2026'
});

// --- Structurred Json Logger & Metrics Middleware ---
function log(level, msg, extra = {}) {
    console.log(JSON.stringify({
        timestamp: new Date().toISOString(),
        level,
        service: SERVICE,
        hostname: os.hostname(),
        msg,
        ...extra
    }));
}

app.use((req, res, next )  => {
    if (req.path === '/metrics') return next();
    const start = process.hrtime.bigint();
    res.on('finish', () => {
        const durationSec = Number(process.hrtime.bigint() - start) / 1e9;
        const route = req.route ? req.route.path : req.path;
        const status = String(res.statusCode);
        httpRequestsTotal.inc({ service: SERVICE , method: req.method, route,status });
        httpRequestDuration.observe({ service: SERVICE, method: req.method, route, status}, durationSec);
        log(res.statusCode >= 500 ? 'error' : 'info', 'request_completed',{
            method: req.method,
            path: req.path,
            status: res.statusCode,
            duration_ms: Math.round(durationSec * 1000)
        });
    });
    next();
});

// --- Routes ---
app.get('/health', (req,res) => {
    res.json({ status: 'ok', service: SERVICE });
});

app.get('/db-health', async (req, res) => {
    try {
        const result = await pool.query('SELECT NOW() AS db_time');
        res.json({ status: 'connection', db_time: result.rows[0].db_time });
    } catch (err) {
        log('error', 'db_connection_failed', { error: err.message });
        res.status(500).json({ status: 'error', message: err.message });
    }
});

app.get('/', (req,res) => {
    res.json({ service: SERVICE, message: 'Observability Lab API is running!' });
});

// --- Chaos route: simulated 500 error ---
app.get('/error',(req,res) => {
    log('error', 'simulated_failure_triggered', {reason: 'chaos_test_5xx'});
    res.status(500).json({ error: 'Simulated Internal Server Error' });
});

// --- Chaos route: simulated latency (>500ms SLO breach)
app.get('/slow', async (req, res) => {
    const delayMs = Number(req.query.ms || 1500);
    await new Promise((r) => setTimeout(r,delayMs));
    res.json({ status: 'slow_response', delay_ms: delayMs });
});

app.get('/metrics', async (req, res) => {
    res.set('Content-Type', register.contentType);
    res.end(await register.metrics());
});
app.listen(PORT, () => {
    log('info', 'server_started', { port: PORT });
});