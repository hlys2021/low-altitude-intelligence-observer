import { validateProductionEnv } from './platform-bootstrap';

function secureProductionEnv(): NodeJS.ProcessEnv {
  return {
    NODE_ENV: 'production',
    MONGO_INITDB_ROOT_USERNAME: 'root',
    MONGO_INITDB_ROOT_PASSWORD: 'root-password-0123456789',
    MONGODB_USERNAME: 'clueark_app',
    MONGODB_PASSWORD: 'app-password-01234567890',
    JWT_SECRET: 'jwt-secret-012345678901234567890123456789',
    ADMIN_EMAIL: 'admin@example.test',
    ADMIN_PASSWORD: 'admin-password-012345',
    CRAWLER_INGEST_SECRET: 'ingest-secret-012345678901',
    CRAWLER_SECRET: 'trigger-secret-01234567890',
    FEED_EMBEDDING_API_KEY: 'embedding-key-for-test',
    DEEPSEEK_API_KEY: 'chat-key-for-test',
  };
}

describe('validateProductionEnv', () => {
  it('accepts a production environment with distinct non-placeholder secrets', () => {
    expect(validateProductionEnv(secureProductionEnv())).toEqual([]);
  });

  it('does not apply production-only rules in development', () => {
    expect(validateProductionEnv({ NODE_ENV: 'development' })).toEqual([]);
  });

  it('rejects placeholders, weak secrets, root reuse and duplicate crawler secrets', () => {
    const env = secureProductionEnv();
    env.JWT_SECRET = 'replace_with_secret';
    env.MONGODB_USERNAME = 'root';
    env.MONGODB_PASSWORD = env.MONGO_INITDB_ROOT_PASSWORD;
    env.CRAWLER_SECRET = env.CRAWLER_INGEST_SECRET;

    expect(validateProductionEnv(env)).toEqual(
      expect.arrayContaining([
        'JWT_SECRET:placeholder',
        'JWT_SECRET:min_length_32',
        'MONGODB_USERNAME:must_not_be_root',
        'MONGODB_PASSWORD:must_differ_from_root',
        'CRAWLER_SECRET:must_differ_from_ingest',
      ]),
    );
  });

  it('reports only key names and rules, never secret values', () => {
    const env = secureProductionEnv();
    env.ADMIN_PASSWORD = 'short-secret';
    const result = validateProductionEnv(env).join(',');

    expect(result).toContain('ADMIN_PASSWORD:min_length_16');
    expect(result).not.toContain('short-secret');
  });
});
