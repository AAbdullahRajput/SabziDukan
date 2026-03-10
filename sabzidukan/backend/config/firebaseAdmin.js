// backend/config/firebaseAdmin.js
const admin = require('firebase-admin');
const serviceAccount = require('./sabzidukan-7ed15-firebase-adminsdk-fbsvc-8fe978ca31.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

module.exports = admin;
