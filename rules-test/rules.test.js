const { test, before, after, beforeEach } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, addDoc, collection, writeBatch, serverTimestamp, Timestamp } = require('firebase/firestore');

let env;
const as = (uid, claims) => env.authenticatedContext(uid, claims).firestore();
const seed = (fn) => env.withSecurityRulesDisabled((c) => fn(c.firestore()));
const link = (status) => seed((db) => setDoc(doc(db, 'connections/diet_cli'), {
  dietitianId: 'diet', clientId: 'cli', dietitianName: 'D', clientName: 'C', intro: '', status,
}));

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-nutrivo',
    firestore: { rules: fs.readFileSync(path.join(__dirname, '../firestore.rules'), 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await seed(async (db) => {
    await setDoc(doc(db, 'users/diet'), { role: 'dietitian', banned: false });
    await setDoc(doc(db, 'users/cli'), { role: 'client', banned: false });
    await setDoc(doc(db, 'users/other'), { role: 'dietitian', banned: false });
    await setDoc(doc(db, 'dietitians/diet'), { verification: 'approved', accepting: true });
    await setDoc(doc(db, 'clients/cli'), { consent: true, allergies: 'nuts' });
  });
});

test('health data opens only to the accepted dietitian', async () => {
  await link('pending');
  await assertFails(getDoc(doc(as('diet'), 'clients/cli')));
  await link('active');
  await assertSucceeds(getDoc(doc(as('diet'), 'clients/cli')));
  await assertFails(getDoc(doc(as('other'), 'clients/cli')));
  await link('ended');
  await assertFails(getDoc(doc(as('diet'), 'clients/cli')));
});

test('a client cannot accept their own request', async () => {
  await link('pending');
  await assertFails(updateDoc(doc(as('cli'), 'connections/diet_cli'), { status: 'active' }));
  await assertSucceeds(updateDoc(doc(as('diet'), 'connections/diet_cli'), { status: 'active' }));
});

test('nobody can grant themselves verification or lift a ban', async () => {
  await seed((db) => setDoc(doc(db, 'dietitians/other'), { verification: 'pending' }));
  await assertFails(updateDoc(doc(as('other'), 'dietitians/other'), { verification: 'approved' }));
  await assertSucceeds(updateDoc(doc(as('boss', { admin: true }), 'dietitians/other'), { verification: 'approved' }));
  await seed((db) => updateDoc(doc(db, 'users/cli'), { banned: true }));
  await assertFails(updateDoc(doc(as('cli'), 'users/cli'), { banned: false }));
});

test('blocking stops messages in both directions', async () => {
  await link('active');
  const send = (uid) => addDoc(collection(as(uid), 'connections/diet_cli/messages'),
    { senderId: uid, text: 'hi', sentAt: serverTimestamp() });
  await assertSucceeds(send('cli'));
  await seed((db) => setDoc(doc(db, 'users/cli/blocked/diet'), {}));
  await assertFails(send('cli'));
  await assertFails(send('diet'));
});

test('the dietitian may only add feedback to a meal', async () => {
  await link('active');
  await seed((db) => setDoc(doc(db, 'meals/m'), { clientId: 'cli', day: '2030-01-01', text: 'soup', feedback: '' }));
  await assertSucceeds(updateDoc(doc(as('diet'), 'meals/m'), { feedback: 'good' }));
  await assertFails(updateDoc(doc(as('diet'), 'meals/m'), { text: 'cake' }));
});

test('a time slot cannot be booked twice', async () => {
  await link('active');
  const book = (id) => {
    const db = as('cli');
    const batch = writeBatch(db);
    batch.set(doc(db, 'dietitians/diet/slots/203001010900'), { clientId: 'cli' });
    batch.set(doc(db, `appointments/${id}`), {
      dietitianId: 'diet', clientId: 'cli', slot: '203001010900', status: 'requested',
      start: Timestamp.fromDate(new Date('2030-01-01T09:00:00Z')),
    });
    return batch.commit();
  };
  await assertSucceeds(book('a1'));
  await assertFails(book('a2'));
});
