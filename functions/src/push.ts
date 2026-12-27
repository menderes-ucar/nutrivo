import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { Key, messages } from './messages';

/**
 * Sends a push in the recipient's own language and drops dead tokens.
 * Health details are never put in the payload: it shows on lock screens.
 */
export async function push(uid: string, key: Key, opts: { title?: string; data?: Record<string, string> } = {}) {
  const db = getFirestore();
  const user = (await db.doc(`users/${uid}`).get()).data();
  if (!user || user.banned) return;
  const ref = db.doc(`users/${uid}/private/push`);
  const tokens: string[] = (await ref.get()).data()?.tokens ?? [];
  if (tokens.length === 0) return;

  const text = (messages[user.locale] ?? messages.en)[key];
  const result = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title: opts.title ?? 'Nutrivo', body: text },
    data: { type: key, ...opts.data },
    android: { priority: 'high' },
    apns: { payload: { aps: { sound: 'default' } } },
  });
  const dead = tokens.filter((_, i) => {
    const code = result.responses[i].error?.code;
    return code === 'messaging/registration-token-not-registered' || code === 'messaging/invalid-registration-token';
  });
  if (dead.length) await ref.update({ tokens: FieldValue.arrayRemove(...dead) });
}
