const SENSITIVE_QUERY_KEY_RE =
  /(^|[_-])(access[_-]?token|api[_-]?key|authorization|code|cookie|credential|jwt|password|secret|session|signature|token)($|[_-])/i;

export function redactUrlForLogs(input: string): string {
  try {
    const url = new URL(input, 'http://log-redaction.invalid');
    for (const key of [...url.searchParams.keys()]) {
      if (SENSITIVE_QUERY_KEY_RE.test(key)) url.searchParams.set(key, '<redacted>');
    }
    return `${url.pathname}${url.search}${url.hash}`;
  } catch {
    const queryIndex = input.indexOf('?');
    return queryIndex >= 0 ? `${input.slice(0, queryIndex)}?<redacted>` : input;
  }
}

export function redactSensitiveText(input: string): string {
  return input
    .replace(
      /([?&](?:access[_-]?token|api[_-]?key|authorization|code|cookie|credential|jwt|password|secret|session|signature|token)=)[^&\s]*/gi,
      '$1<redacted>',
    )
    .replace(/(Bearer\s+)[A-Za-z0-9._~+\/-]+/gi, '$1<redacted>')
    .replace(
      /(["'](?:access[_-]?token|api[_-]?key|authorization|cookie|credential|jwt|password|secret|session|signature|token)["']\s*:\s*["'])[^"']*/gi,
      '$1<redacted>',
    );
}
