import http from 'k6/http';
import { check } from 'k6';

export const options = {
  stages: [
    { duration: '1m', target: 2 },
    { duration: '2m', target: 5 },
    { duration: '1m', target: 0 },
  ],
};

export default function () {
  const res = http.post(
    'http://localhost:11434/api/generate',
    JSON.stringify({
      model: 'llama3.2:1b',
      prompt: 'Explain a Kubernetes pod in two sentences.',
      stream: false,
      options: { num_predict: 80 },
    }),
    { headers: { 'Content-Type': 'application/json' }, timeout: '180s' },
  );
  check(res, { 'status is 200': (r) => r.status === 200 });
}
