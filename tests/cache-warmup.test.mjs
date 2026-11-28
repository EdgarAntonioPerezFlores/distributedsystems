import test from 'node:test';
import assert from 'node:assert/strict';
import { waitForCacheWarmup } from '../application/cache-warmup.js';

test('devuelve producto calentado por el worker sin consultar SQL', async () => {
  let reads = 0;
  let published = 0;
  const cached = await waitForCacheWarmup({
    refresh: async () => { published++; },
    read: async () => (++reads === 3 ? '[{"sku":"ST-001"}]' : null),
    wait: async () => {},
  });
  assert.equal(published, 1);
  assert.equal(reads, 3);
  assert.equal(cached, '[{"sku":"ST-001"}]');
});

test('si no llega la respuesta de cache retorna null para habilitar fallback SQL', async () => {
  let reads = 0;
  const cached = await waitForCacheWarmup({
    refresh: async () => {},
    read: async () => { reads++; return null; },
    attempts: 8,
    wait: async () => {},
  });
  assert.equal(cached, null);
  assert.equal(reads, 8);
});

test('si RabbitMQ no responde, consulta SQL queda habilitada sin esperar', async () => {
  let polls = 0;
  const cached = await waitForCacheWarmup({
    refresh: async () => { throw new Error('broker unreachable'); },
    read: async () => { polls++; return null; },
    wait: async () => {},
  });
  assert.equal(cached, null);
  assert.equal(polls, 0);
});

test('si Redis rechaza una lectura de refresco, queda habilitado fallback SQL', async () => {
  const cached = await waitForCacheWarmup({
    refresh: async () => {},
    read: async () => { throw new Error('redis unavailable'); },
    wait: async () => {},
  });
  assert.equal(cached, null);
});
