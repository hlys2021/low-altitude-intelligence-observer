'use strict';

async function main() {
  const response = await fetch('http://127.0.0.1:3000/api/admin/auth/login', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      account: process.env.ADMIN_EMAIL,
      password: process.env.ADMIN_PASSWORD,
    }),
  });
  const payload = await response.json();
  const data = payload?.data || payload;
  const summary = {
    status: response.status,
    role: data?.user?.role || null,
    tokenPresent: Boolean(data?.token || data?.accessToken || data?.access_token),
  };
  console.log(JSON.stringify(summary));
  if (!response.ok || summary.role !== 'admin' || !summary.tokenPresent) process.exitCode = 1;
}

void main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
