const API_URL = process.env.API_URL || 'http://api-service:3000';
const INTERVAL_MS = Number(process.env.INTERVAL_MS || 5000);

function log(level, msg, extra = {}) {
    console.log(JSON.stringify({
        timestamp: new Date().toISOString(),
        level,
        service: 'worker-service',
        msg,
        ...extra
    }));
}

async function pingApi(){
    const start = Date.now();
    try{
        const res = await fetch(`${API_URL}/db-health`);
        const body = await res.json();
        log(res.ok ? 'info' : 'error', 'worker_heartbeat', {
            status: res.status,
            duration_ms: Date.now() - start,
            db_status: body.status
        });
    } catch (err) {
        log('error', 'worker_api_unreachable',{
            error: err.message,
            duration_ms: Date.now() - start
        });
    }
}
log('info', 'worker_started', { api_url: API_URL, interval_ms: INTERVAL_MS});
pingApi();
setInterval(pingApi, INTERVAL_MS);