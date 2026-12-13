import cf from 'cloudfront';
import crypto from 'crypto';

// HTTP Basic auth for non-production sites. The expected credential lives in the
// associated KeyValueStore as the SHA-256 of the base64 token browsers send, so
// neither this code nor Terraform ever holds it. Anything else gets 401 (fail closed).
const kvs = cf.kvs();

const DENY = {
  statusCode: 401,
  statusDescription: 'Unauthorized',
  headers: {
    'www-authenticate': { value: 'Basic realm="Ginkgo Leaf staging", charset="UTF-8"' },
    'cache-control': { value: 'no-store' },
  },
};

async function handler(event) {
  const header = event.request.headers.authorization;
  if (!header || !header.value.startsWith('Basic ')) {
    return DENY;
  }

  let expected;
  try {
    expected = await kvs.get('credential_sha256');
  } catch (err) {
    return DENY; // no credential configured yet
  }

  const presented = crypto.createHash('sha256').update(header.value.slice(6)).digest('hex');
  return presented === expected ? event.request : DENY;
}
