// Usage (from functions/): GOOGLE_APPLICATION_CREDENTIALS=key.json node set-admin.js you@example.com
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

initializeApp();
(async () => {
  const user = await getAuth().getUserByEmail(process.argv[2]);
  await getAuth().setCustomUserClaims(user.uid, { admin: true });
  console.log(`${user.email} is now an admin. Sign out and in again.`);
})();
