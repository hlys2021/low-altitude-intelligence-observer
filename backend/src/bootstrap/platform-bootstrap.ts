import { QdrantClient } from '@qdrant/js-client-rest';
import IORedis from 'ioredis';
import { ensureQdrantCollections, resolveEmbeddingDimensions } from '../modules/vector-store/collections.setup';
import {
  REQUIRED_ENV_KEYS,
  WORKER_READY_KEY,
  WORKER_WAIT_POLL_MS,
  WORKER_WAIT_TIMEOUT_MS,
} from './bootstrap.constants';

export class PlatformBootstrapError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'PlatformBootstrapError';
  }
}

const PRODUCTION_SECRET_RULES: ReadonlyArray<readonly [string, number]> = [
  ['MONGO_INITDB_ROOT_PASSWORD', 20],
  ['MONGODB_PASSWORD', 20],
  ['JWT_SECRET', 32],
  ['ADMIN_PASSWORD', 16],
  ['CRAWLER_INGEST_SECRET', 24],
  ['CRAWLER_SECRET', 24],
  ['FEED_EMBEDDING_API_KEY', 8],
  ['DEEPSEEK_API_KEY', 8],
];

const PRODUCTION_REQUIRED_KEYS = [
  'MONGO_INITDB_ROOT_USERNAME',
  'MONGODB_USERNAME',
  'ADMIN_EMAIL',
  ...PRODUCTION_SECRET_RULES.map(([key]) => key),
] as const;

const PLACEHOLDER_VALUE_RE = /(change[_-]?me|replace[_-]?with|your[_-]|placeholder)/i;

export function validateProductionEnv(env: NodeJS.ProcessEnv): string[] {
  if (env.NODE_ENV !== 'production') return [];

  const errors: string[] = [];
  for (const key of PRODUCTION_REQUIRED_KEYS) {
    const value = env[key]?.trim() || '';
    if (!value) errors.push(`${key}:missing`);
    else if (PLACEHOLDER_VALUE_RE.test(value)) errors.push(`${key}:placeholder`);
  }

  for (const [key, minLength] of PRODUCTION_SECRET_RULES) {
    const value = env[key]?.trim() || '';
    if (value && value.length < minLength) errors.push(`${key}:min_length_${minLength}`);
  }

  const rootUser = env.MONGO_INITDB_ROOT_USERNAME?.trim();
  const appUser = env.MONGODB_USERNAME?.trim();
  if (rootUser && appUser && rootUser === appUser) errors.push('MONGODB_USERNAME:must_not_be_root');

  const rootPassword = env.MONGO_INITDB_ROOT_PASSWORD?.trim();
  const appPassword = env.MONGODB_PASSWORD?.trim();
  if (rootPassword && appPassword && rootPassword === appPassword) {
    errors.push('MONGODB_PASSWORD:must_differ_from_root');
  }

  const ingestSecret = env.CRAWLER_INGEST_SECRET?.trim();
  const triggerSecret = env.CRAWLER_SECRET?.trim();
  if (ingestSecret && triggerSecret && ingestSecret === triggerSecret) {
    errors.push('CRAWLER_SECRET:must_differ_from_ingest');
  }

  const adminEmail = env.ADMIN_EMAIL?.trim() || '';
  if (adminEmail && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(adminEmail)) {
    errors.push('ADMIN_EMAIL:invalid');
  }

  return [...new Set(errors)].sort();
}

export function assertRequiredEnv(): void {
  const missing: string[] = [];
  for (const key of REQUIRED_ENV_KEYS) {
    const v = process.env[key]?.trim();
    if (!v) missing.push(key);
  }
  if (missing.length) {
    throw new PlatformBootstrapError(
      `缺少必填环境变量：${missing.join(', ')}。请对照 backend/.env.example 配置。`,
    );
  }

  const insecure = validateProductionEnv(process.env);
  if (insecure.length) {
    throw new PlatformBootstrapError(
      `生产环境安全配置校验失败：${insecure.join(', ')}。拒绝使用空值、占位符、弱密钥或复用密钥启动。`,
    );
  }
}

export async function assertRedisReachable(redisUrl: string): Promise<IORedis> {
  const redis = new IORedis(redisUrl, { maxRetriesPerRequest: 1, connectTimeout: 10_000 });
  try {
    const pong = await redis.ping();
    if (pong !== 'PONG') {
      throw new PlatformBootstrapError(`Redis PING 异常：${pong}`);
    }
    return redis;
  } catch (e) {
    await redis.quit().catch(() => undefined);
    const msg = e instanceof Error ? e.message : String(e);
    throw new PlatformBootstrapError(`无法连接 Redis（${redisUrl}）：${msg}`);
  }
}

export async function assertQdrantReady(qdrantUrl: string): Promise<void> {
  const feedCollection = process.env.QDRANT_COLLECTION_FEED?.trim() || 'feed_items';
  const monitorCollection = process.env.QDRANT_COLLECTION_MONITORS?.trim() || 'monitors';
  const client = new QdrantClient({ url: qdrantUrl });
  try {
    await ensureQdrantCollections(
      client,
      feedCollection,
      monitorCollection,
      resolveEmbeddingDimensions(process.env.FEED_EMBEDDING_DIMENSIONS),
    );
  } catch (e) {
    const msg = e instanceof Error ? e.message : String(e);
    throw new PlatformBootstrapError(`Qdrant 初始化失败（${qdrantUrl}）：${msg}`);
  }
}

export async function waitForWorkerReady(redisUrl: string): Promise<void> {
  const redis = new IORedis(redisUrl, { maxRetriesPerRequest: 1, connectTimeout: 10_000 });
  const deadline = Date.now() + WORKER_WAIT_TIMEOUT_MS;
  try {
    while (Date.now() < deadline) {
      const v = await redis.get(WORKER_READY_KEY);
      if (v) return;
      await new Promise((r) => setTimeout(r, WORKER_WAIT_POLL_MS));
    }
    throw new PlatformBootstrapError(
      `Worker 未在 ${WORKER_WAIT_TIMEOUT_MS / 1000}s 内就绪。请先启动 worker：` +
        `本地执行 npm run start:worker:dev 或 npm run dev；Docker 请确认 clueark-worker 容器已运行。`,
    );
  } finally {
    await redis.quit().catch(() => undefined);
  }
}

export function failBootstrapAndExit(error: unknown): never {
  const msg =
    error instanceof PlatformBootstrapError
      ? error.message
      : error instanceof Error
        ? error.message
        : String(error);
  // eslint-disable-next-line no-console
  console.error(`[ClueArk] 启动校验失败，进程退出：\n${msg}`);
  process.exit(1);
}
