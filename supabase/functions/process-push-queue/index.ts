import { createClient } from 'npm:@supabase/supabase-js@2';

type FirebaseServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

type PushQueueRow = {
  id: string;
  profile_id: string;
  notification_id: string;
  retry_count: number | null;
};

function base64UrlEncode(value: string | Uint8Array): string {
  const bytes = typeof value === 'string' ? new TextEncoder().encode(value) : value;
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

async function createFirebaseAccessToken(account: FirebaseServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = base64UrlEncode(JSON.stringify({
    iss: account.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = header + '.' + claims;
  const pem = account.private_key
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replace(/\s/g, '');
  const keyBytes = Uint8Array.from(atob(pem), (char) => char.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    'pkcs8',
    keyBytes,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = new Uint8Array(await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  ));
  const assertion = unsigned + '.' + base64UrlEncode(signature);
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  const data = await response.json();
  if (!response.ok || typeof data.access_token !== 'string') {
    throw new Error('Firebase OAuth token request failed: ' + JSON.stringify(data));
  }
  return data.access_token;
}

Deno.serve(async (request) => {
  if (request.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed.' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const serviceAccountJson = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON');

  if (!supabaseUrl || !serviceRoleKey) {
    return new Response(JSON.stringify({ error: 'Supabase service configuration is missing.' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  if (request.headers.get('Authorization') !== 'Bearer ' + serviceRoleKey) {
    return new Response(JSON.stringify({ error: 'Service role authorization required.' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  if (!serviceAccountJson) {
    return new Response(JSON.stringify({
      error: 'FIREBASE_SERVICE_ACCOUNT_JSON secret must be configured before push delivery can run.',
    }), {
      status: 503,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  let account: FirebaseServiceAccount;
  try {
    account = JSON.parse(serviceAccountJson) as FirebaseServiceAccount;
    if (!account.project_id || !account.client_email || !account.private_key) {
      throw new Error('Firebase service account JSON is incomplete.');
    }
  } catch (error) {
    return new Response(JSON.stringify({ error: String(error) }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const accessToken = await createFirebaseAccessToken(account);
    const now = new Date().toISOString();
    const { data: queue, error: queueError } = await supabase
      .from('push_queue')
      .select('id,profile_id,notification_id,retry_count')
      .eq('status', 'pending')
      .or('scheduled_at.is.null,scheduled_at.lte.' + now)
      .order('created_at', { ascending: true })
      .limit(50);

    if (queueError) throw queueError;

    let sent = 0;
    let skipped = 0;
    let retried = 0;

    for (const item of (queue ?? []) as PushQueueRow[]) {
      const { data: notification, error: notificationError } = await supabase
        .from('notifications')
        .select('id,recipient_profile_id,title,message,notification_type,reference_type,reference_id,entity_type,entity_id,action_type,action_value,metadata')
        .eq('id', item.notification_id)
        .eq('recipient_profile_id', item.profile_id)
        .is('deleted_at', null)
        .maybeSingle();

      if (notificationError) throw notificationError;
      if (!notification) {
        await supabase.from('push_queue').update({
          status: 'skipped',
          processed_at: now,
        }).eq('id', item.id);
        skipped++;
        continue;
      }

      const { data: devices, error: deviceError } = await supabase
        .from('device_tokens')
        .select('id,token')
        .eq('profile_id', item.profile_id)
        .eq('is_active', true);

      if (deviceError) throw deviceError;
      if (!devices?.length) {
        await supabase.from('push_queue').update({
          status: 'no_device',
          processed_at: now,
        }).eq('id', item.id);
        skipped++;
        continue;
      }

      const dataPayload: Record<string, string> = {
        notification_id: notification.id,
        notification_type: notification.notification_type ?? '',
        reference_type: notification.reference_type ?? '',
        reference_id: notification.reference_id ?? '',
        entity_type: notification.entity_type ?? '',
        entity_id: notification.entity_id ?? '',
        action_type: notification.action_type ?? '',
        action_value: notification.action_value ?? '',
      };

      let successes = 0;
      let failures = 0;
      for (const device of devices) {
        const response = await fetch(
          'https://fcm.googleapis.com/v1/projects/' + account.project_id + '/messages:send',
          {
            method: 'POST',
            headers: {
              Authorization: 'Bearer ' + accessToken,
              'Content-Type': 'application/json',
            },
            body: JSON.stringify({
              message: {
                token: device.token,
                notification: {
                  title: notification.title,
                  body: notification.message ?? '',
                },
                data: dataPayload,
                android: {
                  priority: 'HIGH',
                  notification: {
                    channel_id: 'twimzi_updates',
                  },
                },
              },
            }),
          },
        );

        if (response.ok) {
          successes++;
          continue;
        }

        failures++;
        const errorBody = await response.json().catch(() => ({}));
        const errorText = JSON.stringify(errorBody);
        if (errorText.includes('UNREGISTERED') || errorText.includes('INVALID_ARGUMENT')) {
          await supabase.from('device_tokens').update({
            is_active: false,
            updated_at: now,
          }).eq('id', device.id);
        }
      }

      if (successes > 0) {
        await supabase.from('push_queue').update({
          status: 'sent',
          processed_at: now,
        }).eq('id', item.id);
        await supabase.from('notifications').update({
          is_sent: true,
          sent_at: now,
          updated_at: now,
        }).eq('id', notification.id);
        sent++;
      } else {
        const retryCount = (item.retry_count ?? 0) + 1;
        const exhausted = retryCount >= 5;
        const nextAttempt = new Date(Date.now() + Math.min(60 * 60, 30 * 2 ** retryCount) * 1000).toISOString();
        await supabase.from('push_queue').update({
          status: exhausted ? 'failed' : 'pending',
          retry_count: retryCount,
          scheduled_at: exhausted ? now : nextAttempt,
          processed_at: exhausted ? now : null,
        }).eq('id', item.id);
        retried++;
      }
    }

    return new Response(JSON.stringify({
      processed: (queue ?? []).length,
      sent,
      skipped,
      retried,
    }), {
      headers: { 'Content-Type': 'application/json' },
    });
  } catch (error) {
    console.error('Push queue processing failed:', error);
    return new Response(JSON.stringify({ error: String(error) }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
});
