import { redactSensitiveText, redactUrlForLogs } from './log-redaction.util';

describe('redactUrlForLogs', () => {
  it('redacts sensitive query values and keeps non-sensitive context', () => {
    expect(redactUrlForLogs('/api/login?token=abc123&locale=zh-CN')).toBe(
      '/api/login?token=%3Credacted%3E&locale=zh-CN',
    );
  });

  it('redacts common compound secret names case-insensitively', () => {
    const output = redactUrlForLogs('/callback?API_KEY=secret&access_token=token&code=value');
    expect(output).not.toContain('secret');
    expect(output).not.toContain('token&');
    expect(output).not.toContain('value');
  });

  it('keeps ordinary query values', () => {
    expect(redactUrlForLogs('/api/items?page=2&sort=desc')).toBe('/api/items?page=2&sort=desc');
  });
});

describe('redactSensitiveText', () => {
  it('redacts sensitive query values embedded in exception messages', () => {
    const output = redactSensitiveText(
      'NotFound: /api/missing?access_token=raw-secret&locale=en',
    );
    expect(output).toBe('NotFound: /api/missing?access_token=<redacted>&locale=en');
    expect(output).not.toContain('raw-secret');
  });

  it('redacts bearer credentials and JSON-like secret fields', () => {
    const output = redactSensitiveText(
      'Authorization: Bearer abc.def {"password":"private-value"}',
    );
    expect(output).not.toContain('abc.def');
    expect(output).not.toContain('private-value');
    expect(output).toContain('<redacted>');
  });
});
