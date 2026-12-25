CREATE TABLE IF NOT EXISTS health_checks (
    id SERIAL PRIMARY KEY,
    checked_at TIMESTAMP DEFAULT NOW(),
    service VARCHAR(50) NOT NULL,
    status VARCHAR(20) NOT NULL
);

INSERT INTO health_checks (service,status ) VALUES ('init', 'ok');