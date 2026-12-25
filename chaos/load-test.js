import http from 'k6/http';
import { sleep, check } from 'k6'

export const option = {
    stages: [
        { duration: '30s', target: 10 },
        { duration: '1m', target: 20 },
        { duration: '30s', target: 0 },      
    ],
};

const BASE_URL = --ENV.BASE_URL || 'http://127.0.0.1:3000';

export default function () {
    const res = http.get(`${BASE_URL}/`);
    check(res, { 'status is 200': (r) => r.status === 200});

    if (Math.random() < 0.1){
        http.get(`${BASE_URL}/error`);
    }
    if (Math.random() < 0.1) {
        http.get(`${BASE_URL}/slow?ms=1500`)
    }
    sleep(0.5);
}