'use strict';

const IORedis = require('ioredis');

const redisUrl = String(process.env.REDIS_URL || '').trim();
if (!redisUrl) process.exit(1);

const redis = new IORedis(redisUrl, {
  connectTimeout: 5000,
  lazyConnect: true,
  maxRetriesPerRequest: 1,
});

async function check() {
  try {
    await redis.connect();
    const ready = await redis.get('clueark:worker:ready');
    process.exitCode = ready ? 0 : 1;
  } catch {
    process.exitCode = 1;
  } finally {
    redis.disconnect();
  }
}

void check();
