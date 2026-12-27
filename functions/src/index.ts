import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue, Timestamp, Query } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { setGlobalOptions } from 'firebase-functions/v2';
import { onDocumentCreated, onDocumentWritten } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { push } from './push';

initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });
const db = getFirestore();

export const onMessage = onDocumentCreated('connections/{cid}/messages/{mid}', async (event) => {
  const message = event.data?.data();
  if (!message) return;
  const ref = db.doc(`connections/${event.params.cid}`);
  const c = (await ref.get()).data();
  if (!c) return;
  const fromClient = message.senderId === c.clientId;
  await ref.update({
    lastMessage: String(message.text).slice(0, 120),
    lastAt: message.sentAt,
    [fromClient ? 'unreadDietitian' : 'unreadClient']: FieldValue.increment(1),
  });
  await push(fromClient ? c.dietitianId : c.clientId, 'message', {
    title: fromClient ? c.clientName : c.dietitianName,
    data: { connectionId: event.params.cid },
  });
});

export const onConnection = onDocumentWritten('connections/{cid}', async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after || before?.status === after.status) return;
  if (after.status === 'pending') await push(after.dietitianId, 'request', { title: after.clientName });
  if (after.status === 'active') await push(after.clientId, 'accepted', { title: after.dietitianName });
});

export const onMeal = onDocumentWritten('meals/{id}', async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after) return;
  if (!before) {
    const links = await db.collection('connections')
      .where('clientId', '==', after.clientId).where('status', '==', 'active').get();
    await Promise.all(links.docs.map((d) => push(d.data().dietitianId, 'meal', { title: d.data().clientName, data: { connectionId: d.id } })));
  } else if (after.feedback && before.feedback !== after.feedback) {
    await push(after.clientId, 'feedback');
  }
});

export const onPlan = onDocumentCreated('plans/{id}', async (event) => {
  const plan = event.data?.data();
  if (plan?.clientId) await push(plan.clientId, 'plan');
});

export const onAppointment = onDocumentWritten('appointments/{id}', async (event) => {
  const before = event.data?.before.data();
  const a = event.data?.after.data();
  if (!a || before?.status === a.status) return;
  if (a.status === 'requested') await push(a.dietitianId, 'apptRequested', { title: a.clientName });
  if (a.status === 'confirmed') await push(a.clientId, 'apptConfirmed', { title: a.dietitianName });
  if (a.status === 'cancelled') {
    await Promise.all([
      push(a.clientId, 'apptCancelled', { title: a.dietitianName }),
      push(a.dietitianId, 'apptCancelled', { title: a.clientName }),
    ]);
  }
});

/** Ratings are recomputed from scratch, so retries cannot double count. */
export const onReview = onDocumentWritten('dietitians/{id}/reviews/{clientId}', async (event) => {
  const ref = db.doc(`dietitians/${event.params.id}`);
  const reviews = await ref.collection('reviews').get();
  if (!(await ref.get()).exists) return;
  await ref.update({
    ratingCount: reviews.size,
    ratingSum: reviews.docs.reduce((sum, d) => sum + d.data().stars, 0),
  });
});

/** Hourly: reminders at each user's local time, plus next-day appointment notices. */
export const hourly = onSchedule({ schedule: '0 * * * *', timeoutSeconds: 540 }, async () => {
  const now = new Date();
  const clients = await db.collection('users').where('role', '==', 'client').get();
  for (const doc of clients.docs) {
    const u = doc.data();
    const local = new Date(now.getTime() + (u.utcOffsetMinutes ?? 0) * 60_000);
    const hour = local.getUTCHours();
    const day = local.toISOString().slice(0, 10);
    if (hour === 9 && u.motivation) {
      const n = (local.getUTCDate() % 3) + 1;
      await push(doc.id, `motivation${n as 1 | 2 | 3}`);
    } else if (hour === 14 && u.reminders) {
      const lunch = await db.collection('meals')
        .where('clientId', '==', doc.id).where('day', '==', day).where('type', '==', 'lunch').limit(1).get();
      if (lunch.empty) await push(doc.id, 'lunch');
    } else if (hour === 16 && u.reminders) {
      const water = (await db.doc(`clients/${doc.id}/days/${day}`).get()).data()?.water ?? 0;
      if (water < 5) await push(doc.id, 'water');
    }
  }

  const top = new Date(now);
  top.setUTCMinutes(0, 0, 0);
  const soon = await db.collection('appointments')
    .where('status', '==', 'confirmed')
    .where('start', '>=', Timestamp.fromMillis(top.getTime() + 24 * 3600_000))
    .where('start', '<', Timestamp.fromMillis(top.getTime() + 25 * 3600_000))
    .get();
  for (const d of soon.docs) {
    const a = d.data();
    await Promise.all([
      push(a.clientId, 'apptReminder', { title: a.dietitianName }),
      push(a.dietitianId, 'apptReminder', { title: a.clientName }),
    ]);
  }
});

export const setBanned = onCall(async (request) => {
  if (request.auth?.token.admin !== true) throw new HttpsError('permission-denied', 'Admins only');
  const { uid, banned } = request.data as { uid?: unknown; banned?: unknown };
  if (typeof uid !== 'string' || typeof banned !== 'boolean') throw new HttpsError('invalid-argument', 'uid, banned');
  if (uid === request.auth.uid) throw new HttpsError('failed-precondition', 'Cannot ban yourself');

  await getAuth().updateUser(uid, { disabled: banned });
  if (banned) await getAuth().revokeRefreshTokens(uid);
  await db.doc(`users/${uid}`).update({ banned });
  // A banned dietitian leaves the public directory; unbanning requires re-approval.
  const dietitian = db.doc(`dietitians/${uid}`);
  if ((await dietitian.get()).exists) await dietitian.update({ verification: banned ? 'rejected' : 'pending' });
});

async function deleteAll(query: Query) {
  const snapshot = await query.get();
  for (const doc of snapshot.docs) await db.recursiveDelete(doc.ref);
}

/** Required by both app stores: users can erase their account and data in-app. */
export const deleteMyAccount = onCall({ timeoutSeconds: 540 }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first');

  const appointments = [
    ...(await db.collection('appointments').where('clientId', '==', uid).get()).docs,
    ...(await db.collection('appointments').where('dietitianId', '==', uid).get()).docs,
  ];
  for (const a of appointments) {
    await db.doc(`dietitians/${a.data().dietitianId}/slots/${a.data().slot}`).delete();
    await a.ref.delete();
  }
  const links = await db.collection('connections').where('clientId', '==', uid).get();
  for (const link of links.docs) {
    await db.doc(`dietitians/${link.data().dietitianId}/reviews/${uid}`).delete();
  }
  await deleteAll(db.collection('connections').where('clientId', '==', uid));
  await deleteAll(db.collection('connections').where('dietitianId', '==', uid));
  await deleteAll(db.collection('meals').where('clientId', '==', uid));
  await deleteAll(db.collection('plans').where('clientId', '==', uid));
  await deleteAll(db.collection('plans').where('dietitianId', '==', uid));
  for (const path of [`clients/${uid}`, `dietitians/${uid}`, `users/${uid}`]) {
    await db.recursiveDelete(db.doc(path));
  }
  for (const prefix of ['avatars', 'documents', 'meals']) {
    await getStorage().bucket().deleteFiles({ prefix: `${prefix}/${uid}/` });
  }
  await getAuth().deleteUser(uid);
});
