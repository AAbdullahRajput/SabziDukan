// ============================================================
// SABZIDUKAN — server.js  ARTIFACT 1 of 4
// Setup · Utilities · Auth Routes · Customer Routes
// ============================================================
require('dotenv').config();
const express  = require('express');
const cors     = require('cors');
const bcrypt   = require('bcryptjs');
const jwt      = require('jsonwebtoken');
const mysql    = require('mysql2');
const { v4: uuidv4 } = require('uuid');
const { body, validationResult } = require('express-validator');
const admin    = require('firebase-admin');

const app = express();
app.use(cors());
app.use(express.json());

// ── Debug flag — set DEBUG=true in .env to enable verbose logs ──
const DEBUG = process.env.DEBUG === 'true';
const log   = (...args) => { if (DEBUG) console.log('[DEBUG]', ...args); };
const logErr= (label, err) => console.error(`[ERROR] ${label}:`, err.message || err);

// ============================================================
// DATABASE
// ============================================================
const pool = mysql.createPool({
  host:     process.env.DB_HOST,
  port:     parseInt(process.env.DB_PORT) || 17738,
  user:     process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  ssl: {
    rejectUnauthorized: false  // Required for Aiven
  },
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});
 
const db = pool.promise();
 
db.getConnection()
  .then(conn => {
    console.log('✅ MySQL Connected to Aiven');
    conn.release();
  })
  .catch(err => {
    console.error('❌ DB Connection Failed:', err.message);
  });
// ============================================================
// FIREBASE ADMIN
// ============================================================
try {
  const serviceAccount = require('./config/sabzidukan-7ed15-firebase-adminsdk-fbsvc-8fe978ca31.json');
  if (!admin.apps.length) {
    admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
    console.log('✅ Firebase Admin initialized');
  }
} catch (e) {
  console.error('⚠️  Firebase init failed (OTP features will not work):', e.message);
}

// ============================================================
// UTILITIES
// ============================================================

// ── Activity Log (immutable — FR-14) ─────────────────────────
const logActivity = async ({
  performedBy, actionType, recordType, recordId,
  oldValues, newValues, description,
}) => {
  try {
    await db.query(
      `INSERT INTO activity_log
         (performed_by, action_type, record_type, record_id, old_values, new_values, description)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        performedBy,
        actionType,
        recordType  || null,
        recordId    || null,
        oldValues   ? JSON.stringify(oldValues)  : null,
        newValues   ? JSON.stringify(newValues)  : null,
        description || null,
      ]
    );
    log('logActivity ->', actionType, '| record:', recordType, recordId);
  } catch (err) { logErr('logActivity', err); }
};

// ── Send Notification ─────────────────────────────────────────
const sendNotification = async ({
  recipientId, type, title, titleUrdu,
  body: bodyText, bodyUrdu, relatedRecordType, relatedRecordId,
}) => {
  try {
    await db.query(
      `INSERT INTO notifications
         (recipient_id, type, title, title_urdu, body, body_urdu,
          related_record_type, related_record_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        recipientId, type, title,
        titleUrdu         || null,
        bodyText          || null,
        bodyUrdu          || null,
        relatedRecordType || null,
        relatedRecordId   || null,
      ]
    );
    log('sendNotification ->', type, '-> recipient', recipientId);
  } catch (err) { logErr('sendNotification', err); }
};

// ── Notify All Active Owners ──────────────────────────────────
const notifyOwner = async ({
  type, title, titleUrdu, body: bodyText,
  bodyUrdu, relatedRecordType, relatedRecordId,
}) => {
  try {
    const [owners] = await db.query(
      `SELECT id FROM users WHERE role = 'owner' AND is_active = 1`
    );
    for (const owner of owners) {
      await sendNotification({
        recipientId: owner.id, type, title, titleUrdu,
        body: bodyText, bodyUrdu, relatedRecordType, relatedRecordId,
      });
    }
    log('notifyOwner ->', type, '| owners notified:', owners.length);
  } catch (err) { logErr('notifyOwner', err); }
};

// ── Get Customer Outstanding Balance ─────────────────────────
const getCustomerBalance = async (customerId) => {
  const [[row]] = await db.query(
    `SELECT COALESCE(SUM(balance_due), 0) AS total
     FROM transactions
     WHERE customer_id = ? AND status IN ('unpaid','partial') AND is_return = 0`,
    [customerId]
  );
  return parseFloat(row.total) || 0;
};

// ── Unique ID Generator ───────────────────────────────────────
const prefixMap = {
  owner: 'OWN', manager: 'MGR', employee: 'EMP',
  customer: 'CUS', vendor: 'VND', customer_vendor: 'CVN',
};

const generateUniqueId = async (role) => {
  const prefix = prefixMap[role] || 'USR';
  const [rows] = await db.query(
    `SELECT unique_id FROM users WHERE unique_id LIKE ? ORDER BY id DESC LIMIT 1`,
    [`${prefix}-%`]
  );
  let nextNum = 1;
  if (rows.length > 0) {
    const parts = rows[0].unique_id.split('-');
    nextNum = parseInt(parts[1] || '0', 10) + 1;
  }
  const id = `${prefix}-${String(nextNum).padStart(4, '0')}`;
  log('generateUniqueId ->', id);
  return id;
};

// ── Transaction Reference Generator ──────────────────────────
const generateTxnRef = async () => {
  const today = new Date().toISOString().slice(0, 10).replace(/-/g, '');
  const [rows] = await db.query(
    `SELECT txn_ref FROM transactions WHERE txn_ref LIKE ? ORDER BY id DESC LIMIT 1`,
    [`TXN-${today}-%`]
  );
  let nextNum = 1;
  if (rows.length > 0) {
    nextNum = parseInt(rows[0].txn_ref.split('-')[2] || '0', 10) + 1;
  }
  const ref = `TXN-${today}-${String(nextNum).padStart(3, '0')}`;
  log('generateTxnRef ->', ref);
  return ref;
};

// ============================================================
// USER MODEL HELPERS
// ============================================================
const getUserByPhone = async (phone) => {
  const [r] = await db.execute('SELECT * FROM users WHERE phone = ?', [phone]);
  return r[0];
};
const getUserByUniqueId = async (uid) => {
  const [r] = await db.execute('SELECT * FROM users WHERE unique_id = ?', [uid]);
  return r[0];
};
const phoneExists = async (phone) => {
  const [r] = await db.execute('SELECT id FROM users WHERE phone = ?', [phone]);
  return r.length > 0;
};
const updateLastLogin = async (userId) => {
  await db.execute('UPDATE users SET last_login = NOW() WHERE id = ?', [userId]);
};
const updatePassword = async (phone, hash) => {
  await db.execute(
    'UPDATE users SET password = ?, updated_at = NOW() WHERE phone = ?', [hash, phone]
  );
};
const createUser = async ({ fullName, phone, nickname, password, role, vendorName }) => {
  const uniqueId = await generateUniqueId(role);
  const [result] = await db.execute(
    `INSERT INTO users
       (unique_id, full_name, phone, nickname, password, role, vendor_name, is_active, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, 1, NOW())`,
    [uniqueId, fullName, phone, nickname, password, role, vendorName || null]
  );
  return { insertId: result.insertId, uniqueId };
};

// ============================================================
// MIDDLEWARE
// ============================================================

// ── JWT Auth ──────────────────────────────────────────────────
const verifyToken = (req, res, next) => {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    log('verifyToken FAIL - no token');
    return res.status(401).json({ success: false, message: 'No token provided' });
  }
  try {
    req.user = jwt.verify(authHeader.split(' ')[1], process.env.JWT_SECRET);
    log('verifyToken OK - user:', req.user.id, req.user.role);
    next();
  } catch (e) {
    log('verifyToken FAIL -', e.message);
    return res.status(401).json({ success: false, message: 'Invalid or expired token' });
  }
};

// ── Role Guards ───────────────────────────────────────────────
const isOwner = (req, res, next) => {
  log('isOwner check - role:', req.user.role);
  return req.user.role === 'owner'
    ? next()
    : res.status(403).json({ success: false, message: 'Owner access only' });
};

const isManager = (req, res, next) => {
  log('isManager check - role:', req.user.role);
  return ['owner', 'manager'].includes(req.user.role)
    ? next()
    : res.status(403).json({ success: false, message: 'Manager/Owner only' });
};

const isCustomer = (req, res, next) => {
  log('isCustomer check - role:', req.user.role);
  return ['customer', 'customer_vendor'].includes(req.user.role)
    ? next()
    : res.status(403).json({ success: false, message: 'Customer access only' });
};

// ── Validation Helpers ────────────────────────────────────────
const handleValidationErrors = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    log('Validation errors:', errors.array());
    return res.status(400).json({ success: false, message: errors.array()[0].msg });
  }
  next();
};

const validateRegister = [
  body('fullName').notEmpty().withMessage('Full name is required').isLength({ min: 2 }),
  body('phone').notEmpty().matches(/^03[0-9]{9}$/).withMessage('Enter a valid Pakistani phone number (03XXXXXXXXX)'),
  body('nickname').notEmpty().isLength({ min: 2 }).withMessage('Nickname must be at least 2 characters'),
  body('password').notEmpty().isLength({ min: 6 }).withMessage('Password must be at least 6 characters'),
  body('vendorName').if(body('isVendor').equals('true')).notEmpty().withMessage('Vendor name required'),
  handleValidationErrors,
];

const validateLogin = [
  body('identifier').notEmpty().withMessage('Phone number or ID is required'),
  body('password').notEmpty().withMessage('Password is required'),
  handleValidationErrors,
];

// ============================================================
// AUTH ROUTES  —  /api/auth
// ============================================================
// ENDPOINTS:
//   POST /api/auth/register        — register new customer/vendor
//   POST /api/auth/login           — login (phone or uniqueId)
//   POST /api/auth/reset-password  — reset password via Firebase OTP
// ============================================================
const authRouter = express.Router();

// ── POST /api/auth/register ───────────────────────────────────
authRouter.post('/register', validateRegister, async (req, res) => {
  log('AUTH /register - body:', req.body);
  try {
    const { fullName, phone, nickname, password, isVendor, vendorName } = req.body;

    if (await phoneExists(phone))
      return res.status(400).json({ success: false, message: 'Phone number already registered' });

    const hashedPassword = await bcrypt.hash(password, 12);
    const role = isVendor === true || isVendor === 'true' ? 'customer_vendor' : 'customer';
    const { insertId, uniqueId } = await createUser({
      fullName, phone, nickname,
      password: hashedPassword,
      role,
      vendorName: isVendor ? vendorName : null,
    });

    const token = jwt.sign(
      { id: insertId, uniqueId, role },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN }
    );

    log('AUTH /register SUCCESS - uniqueId:', uniqueId, 'role:', role);
    return res.status(201).json({
      success: true,
      message: 'Account created successfully',
      data: { uniqueId, fullName, phone, nickname, role, token },
    });
  } catch (err) {
    logErr('AUTH /register', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/auth/login ──────────────────────────────────────
authRouter.post('/login', validateLogin, async (req, res) => {
  log('AUTH /login - identifier:', req.body.identifier);
  try {
    const { identifier, password } = req.body;

    let user = await getUserByPhone(identifier);
    if (!user) user = await getUserByUniqueId(identifier);
    if (!user)
      return res.status(401).json({ success: false, message: 'Invalid phone number, ID, or password' });
    if (!user.is_active)
      return res.status(403).json({ success: false, message: 'Account deactivated. Contact the owner.' });

    const valid = await bcrypt.compare(password, user.password);
    if (!valid)
      return res.status(401).json({ success: false, message: 'Invalid phone number, ID, or password' });

    await updateLastLogin(user.id);

    const token = jwt.sign(
      { id: user.id, uniqueId: user.unique_id, role: user.role },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN }
    );

    log('AUTH /login SUCCESS - userId:', user.id, 'role:', user.role);
    return res.json({
      success: true,
      message: 'Login successful',
      data: {
        uniqueId: user.unique_id,
        fullName: user.full_name,
        phone:    user.phone,
        nickname: user.nickname,
        role:     user.role,
        token,
      },
    });
  } catch (err) {
    logErr('AUTH /login', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/auth/reset-password ─────────────────────────────
authRouter.post('/reset-password', async (req, res) => {
  log('AUTH /reset-password - phone:', req.body.phone);
  try {
    const { phone, newPassword, firebaseToken } = req.body;
    if (!phone || !newPassword || !firebaseToken)
      return res.status(400).json({ success: false, message: 'phone, newPassword, and firebaseToken are required' });
    if (newPassword.length < 6)
      return res.status(400).json({ success: false, message: 'Password must be at least 6 characters' });

    let decodedToken;
    try {
      decodedToken = await admin.auth().verifyIdToken(firebaseToken);
    } catch (e) {
      log('Firebase token verify failed:', e.message);
      return res.status(401).json({ success: false, message: 'Invalid or expired verification token' });
    }

    const normalize = (p) => {
      const c = p.replace(/[\s\-]/g, '');
      return c.startsWith('0') ? `+92${c.slice(1)}` : c.startsWith('+') ? c : `+92${c}`;
    };
    if (decodedToken.phone_number !== normalize(phone))
      return res.status(403).json({ success: false, message: 'Phone number does not match verification token' });

    let user = await getUserByPhone(phone);
    if (!user) user = await getUserByPhone(phone.startsWith('+92') ? '0' + phone.slice(3) : phone);
    if (!user)
      return res.status(404).json({ success: false, message: 'No account found with this phone number' });

    await updatePassword(user.phone, await bcrypt.hash(newPassword, 12));
    log('AUTH /reset-password SUCCESS - phone:', phone);
    return res.json({ success: true, message: 'Password reset successfully' });
  } catch (err) {
    logErr('AUTH /reset-password', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// CUSTOMER ROUTES  —  /api/customer
// ============================================================
// ENDPOINTS:
//   GET  /api/customer/profile                    — get own profile
//   PUT  /api/customer/profile                    — update name/nickname
//   PUT  /api/customer/change-password            — change password
//   GET  /api/customer/balance                    — outstanding balance
//   GET  /api/customer/summary                    — purchase/payment stats
//   GET  /api/customer/transactions               — list own transactions (filters: type,status,from,to,isReturn)
//   GET  /api/customer/transactions/:id           — single transaction detail
//   GET  /api/customer/payments                   — list own payments (filters: from,to)
//   GET  /api/customer/receipt                    — dues receipt
//   GET  /api/customer/notifications              — list notifications
//   PUT  /api/customer/notifications/read-all     — mark all read  ← BEFORE /:id/read
//   PUT  /api/customer/notifications/:id/read     — mark one read
// ============================================================
const customerRouter = express.Router();
customerRouter.use(verifyToken, isCustomer);

// ── GET /api/customer/profile ─────────────────────────────────
customerRouter.get('/profile', async (req, res) => {
  log('CUSTOMER /profile - userId:', req.user.id);
  try {
    const [[customer]] = await db.query(
      `SELECT
         u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.role,
         u.vendor_name, u.is_active, u.lang_pref, u.created_at, u.last_login,
         COALESCE(
           (SELECT SUM(t.balance_due) FROM transactions t
            WHERE t.customer_id = u.id AND t.status IN ('unpaid','partial') AND t.is_return = 0), 0
         ) AS outstandingBalance,
         (SELECT COUNT(*) FROM transactions t WHERE t.customer_id = u.id AND t.is_return = 0) AS totalPurchases,
         (SELECT COALESCE(SUM(t.total_amount), 0) FROM transactions t
          WHERE t.customer_id = u.id AND t.is_return = 0)                           AS totalBought,
         (SELECT COALESCE(SUM(p.amount), 0) FROM payments p WHERE p.customer_id = u.id) AS totalPaid,
         EXISTS(
           SELECT 1 FROM transactions t
           WHERE t.customer_id = u.id AND t.status IN ('unpaid','partial')
             AND t.due_date IS NOT NULL AND t.due_date < CURDATE()
         )                                                                           AS isOverdue,
         (SELECT MIN(t.due_date) FROM transactions t
          WHERE t.customer_id = u.id AND t.status IN ('unpaid','partial')
            AND t.due_date IS NOT NULL)                                              AS nearestDueDate
       FROM users u
       WHERE u.id = ? AND u.role IN ('customer','customer_vendor')`,
      [req.user.id]
    );
    if (!customer)
      return res.status(404).json({ success: false, message: 'Customer not found' });
    return res.json({
      success: true,
      data: {
        ...customer,
        isOverdue:          Boolean(customer.isOverdue),
        outstandingBalance: parseFloat(customer.outstandingBalance || 0),
      },
    });
  } catch (err) {
    logErr('CUSTOMER /profile', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/customer/profile ─────────────────────────────────
customerRouter.put('/profile', async (req, res) => {
  log('CUSTOMER PUT /profile - userId:', req.user.id, '| body:', req.body);
  try {
    const { fullName, nickname } = req.body;
    if (!fullName && nickname === undefined)
      return res.status(400).json({ success: false, message: 'Provide fullName or nickname to update' });

    const [[old]] = await db.query(
      `SELECT full_name, nickname FROM users WHERE id = ?`, [req.user.id]
    );
    const newFullName = fullName  || old.full_name;
    const newNickname = nickname !== undefined ? nickname : old.nickname;

    await db.query(
      `UPDATE users SET full_name = ?, nickname = ?, updated_at = NOW() WHERE id = ?`,
      [newFullName, newNickname, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'customer_self_update',
      recordType: 'users', recordId: req.user.id,
      oldValues: { full_name: old.full_name, nickname: old.nickname },
      newValues: { full_name: newFullName,   nickname: newNickname },
      description: `Customer ${req.user.uniqueId} updated their own profile`,
    });
    return res.json({ success: true, message: 'Profile updated successfully' });
  } catch (err) {
    logErr('CUSTOMER PUT /profile', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/customer/change-password ─────────────────────────
customerRouter.put('/change-password', async (req, res) => {
  log('CUSTOMER /change-password - userId:', req.user.id);
  try {
    const { currentPassword, newPassword } = req.body;
    if (!currentPassword || !newPassword)
      return res.status(400).json({ success: false, message: 'currentPassword and newPassword are required' });
    if (newPassword.length < 6)
      return res.status(400).json({ success: false, message: 'New password must be at least 6 characters' });

    const [[user]] = await db.query(
      `SELECT password, phone FROM users WHERE id = ?`, [req.user.id]
    );
    if (!await bcrypt.compare(currentPassword, user.password))
      return res.status(401).json({ success: false, message: 'Current password is incorrect' });

    await updatePassword(user.phone, await bcrypt.hash(newPassword, 12));
    await logActivity({
      performedBy: req.user.id, actionType: 'password_changed',
      recordType: 'users', recordId: req.user.id,
      description: `Customer ${req.user.uniqueId} changed their password`,
    });
    return res.json({ success: true, message: 'Password changed successfully' });
  } catch (err) {
    logErr('CUSTOMER /change-password', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/balance ─────────────────────────────────
customerRouter.get('/balance', async (req, res) => {
  log('CUSTOMER /balance - userId:', req.user.id);
  try {
    const [[bal]] = await db.query(
      `SELECT
         COALESCE(SUM(balance_due), 0)                          AS outstandingBalance,
         COUNT(*)                                               AS unpaidCount,
         MIN(due_date)                                          AS nearestDueDate,
         MAX(CASE WHEN due_date < CURDATE() THEN 1 ELSE 0 END) AS isOverdue
       FROM transactions
       WHERE customer_id = ? AND status IN ('unpaid','partial') AND is_return = 0`,
      [req.user.id]
    );
    const [[paid]] = await db.query(
      `SELECT COALESCE(SUM(amount), 0) AS totalPaid FROM payments WHERE customer_id = ?`,
      [req.user.id]
    );
    return res.json({
      success: true,
      data: {
        outstandingBalance: parseFloat(bal.outstandingBalance || 0),
        unpaidCount:        bal.unpaidCount,
        nearestDueDate:     bal.nearestDueDate,
        isOverdue:          Boolean(bal.isOverdue),
        totalPaid:          parseFloat(paid.totalPaid || 0),
      },
    });
  } catch (err) {
    logErr('CUSTOMER /balance', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/summary ─────────────────────────────────
customerRouter.get('/summary', async (req, res) => {
  log('CUSTOMER /summary - userId:', req.user.id);
  try {
    const [[txnStats]] = await db.query(
      `SELECT
         COUNT(*)                                                                               AS totalTransactions,
         COALESCE(SUM(CASE WHEN is_return = 0 THEN total_amount ELSE 0 END), 0)                AS totalBought,
         COALESCE(SUM(CASE WHEN type='cash'   AND is_return=0 THEN total_amount ELSE 0 END),0) AS cashPurchases,
         COALESCE(SUM(CASE WHEN type='credit' AND is_return=0 THEN total_amount ELSE 0 END),0) AS creditPurchases,
         COALESCE(SUM(CASE WHEN status IN ('unpaid','partial') AND is_return=0
           THEN balance_due ELSE 0 END),0)                                                     AS outstandingBalance,
         COALESCE(SUM(CASE WHEN is_return = 1 THEN total_amount ELSE 0 END), 0)                AS totalReturns,
         COUNT(CASE WHEN status IN ('unpaid','partial') AND is_return=0 THEN 1 END)            AS unpaidCount,
         MAX(CASE WHEN due_date < CURDATE() AND status IN ('unpaid','partial')
           THEN 1 ELSE 0 END)                                                                  AS isOverdue,
         MAX(created_at)                                                                        AS lastPurchaseDate
       FROM transactions WHERE customer_id = ?`,
      [req.user.id]
    );
    const [[payStats]] = await db.query(
      `SELECT
         COALESCE(SUM(amount),0) AS totalPaid,
         COUNT(*)                AS paymentCount,
         MAX(paid_at)            AS lastPaymentDate
       FROM payments WHERE customer_id = ?`,
      [req.user.id]
    );
    return res.json({
      success: true,
      data: { ...txnStats, ...payStats, isOverdue: Boolean(txnStats.isOverdue) },
    });
  } catch (err) {
    logErr('CUSTOMER /summary', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/transactions ───────────────────────────
customerRouter.get('/transactions', async (req, res) => {
  log('CUSTOMER /transactions - userId:', req.user.id, '| query:', req.query);
  try {
    const { type, status, from, to, isReturn } = req.query;
    let q = `
      SELECT t.*, u.full_name AS recordedByName,
        GROUP_CONCAT(
          CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg @ Rs',ti.price_per_kg)
          ORDER BY ti.id SEPARATOR ' | '
        ) AS itemsSummary
      FROM transactions t
      JOIN  users u ON u.id = t.recorded_by
      LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
      WHERE t.customer_id = ?`;
    const params = [req.user.id];

    if (isReturn !== undefined) { q += ' AND t.is_return = ?';         params.push(isReturn === 'true' ? 1 : 0); }
    if (type)                   { q += ' AND t.type = ?';              params.push(type); }
    if (status)                 { q += ' AND t.status = ?';            params.push(status); }
    if (from)                   { q += ' AND DATE(t.created_at) >= ?'; params.push(from); }
    if (to)                     { q += ' AND DATE(t.created_at) <= ?'; params.push(to); }
    q += ' GROUP BY t.id ORDER BY t.created_at DESC';

    const [txns] = await db.query(q, params);
    log('CUSTOMER /transactions - found:', txns.length);
    return res.json({ success: true, data: txns });
  } catch (err) {
    logErr('CUSTOMER /transactions', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/transactions/:id ───────────────────────
customerRouter.get('/transactions/:id', async (req, res) => {
  log('CUSTOMER /transactions/:id - txnId:', req.params.id, 'userId:', req.user.id);
  try {
    const [[txn]] = await db.query(
      `SELECT t.*, u.full_name AS recordedByName
       FROM transactions t
       JOIN users u ON u.id = t.recorded_by
       WHERE t.id = ? AND t.customer_id = ?`,
      [req.params.id, req.user.id]
    );
    if (!txn)
      return res.status(404).json({ success: false, message: 'Transaction not found' });
    const [items] = await db.query(
      `SELECT * FROM transaction_items WHERE transaction_id = ? ORDER BY id`,
      [req.params.id]
    );
    return res.json({ success: true, data: { ...txn, items } });
  } catch (err) {
    logErr('CUSTOMER /transactions/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/payments ────────────────────────────────
customerRouter.get('/payments', async (req, res) => {
  log('CUSTOMER /payments - userId:', req.user.id, '| query:', req.query);
  try {
    const { from, to } = req.query;
    let q = `
      SELECT p.*, u.full_name AS receivedByName
      FROM payments p
      JOIN users u ON u.id = p.received_by
      WHERE p.customer_id = ?`;
    const params = [req.user.id];

    if (from) { q += ' AND DATE(p.paid_at) >= ?'; params.push(from); }
    if (to)   { q += ' AND DATE(p.paid_at) <= ?'; params.push(to); }
    q += ' ORDER BY p.paid_at DESC';

    const [payments] = await db.query(q, params);
    const [[totals]] = await db.query(
      `SELECT COALESCE(SUM(amount),0) AS totalPaid, COUNT(*) AS paymentCount
       FROM payments WHERE customer_id = ?`,
      [req.user.id]
    );
    return res.json({ success: true, data: payments, totals });
  } catch (err) {
    logErr('CUSTOMER /payments', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/receipt ─────────────────────────────────
customerRouter.get('/receipt', async (req, res) => {
  log('CUSTOMER /receipt - userId:', req.user.id);
  try {
    const [[customer]] = await db.query(
      `SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname,
              COALESCE(
                (SELECT SUM(t.balance_due) FROM transactions t
                 WHERE t.customer_id = u.id
                   AND t.status IN ('unpaid','partial') AND t.is_return = 0), 0
              ) AS outstandingBalance
       FROM users u WHERE u.id = ?`,
      [req.user.id]
    );
    if (!customer)
      return res.status(404).json({ success: false, message: 'Not found' });

    const [[lastPay]]  = await db.query(
      `SELECT amount, paid_at FROM payments WHERE customer_id = ? ORDER BY paid_at DESC LIMIT 1`,
      [req.user.id]
    );
    const [unpaidTxns] = await db.query(
      `SELECT t.txn_ref, t.type, t.total_amount, t.balance_due, t.due_date, t.created_at,
              GROUP_CONCAT(ti.vegetable_name ORDER BY ti.id SEPARATOR ', ') AS items
       FROM transactions t
       LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
       WHERE t.customer_id = ? AND t.status IN ('unpaid','partial') AND t.is_return = 0
       GROUP BY t.id ORDER BY t.due_date ASC`,
      [req.user.id]
    );
    const [[shop]] = await db.query(
      `SELECT shop_name, phone, address FROM shop_settings WHERE id = 1`
    );
    return res.json({
      success: true,
      data: {
        customer,
        last_payment:        lastPay    || null,
        unpaid_transactions: unpaidTxns,
        shop:                shop       || {},
        generated_at:        new Date().toISOString(),
      },
    });
  } catch (err) {
    logErr('CUSTOMER /receipt', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/customer/notifications ──────────────────────────
customerRouter.get('/notifications', async (req, res) => {
  log('CUSTOMER /notifications - userId:', req.user.id);
  try {
    const [notifs]   = await db.query(
      `SELECT * FROM notifications WHERE recipient_id = ? ORDER BY created_at DESC LIMIT 100`,
      [req.user.id]
    );
    const [[unread]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM notifications WHERE recipient_id = ? AND is_read = 0`,
      [req.user.id]
    );
    return res.json({ success: true, data: notifs, unreadCount: unread.cnt });
  } catch (err) {
    logErr('CUSTOMER /notifications', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/customer/notifications/read-all  ← BEFORE /:id/read
customerRouter.put('/notifications/read-all', async (req, res) => {
  log('CUSTOMER /notifications/read-all - userId:', req.user.id);
  try {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE recipient_id = ?', [req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER /notifications/read-all', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/customer/notifications/:id/read ─────────────────
customerRouter.put('/notifications/:id/read', async (req, res) => {
  log('CUSTOMER /notifications/:id/read - notifId:', req.params.id, 'userId:', req.user.id);
  try {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE id = ? AND recipient_id = ?',
      [req.params.id, req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER /notifications/:id/read', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── EXPORT for use in Artifact 2 ─────────────────────────────
module.exports = { app, db, verifyToken, isOwner, isManager, isCustomer,
  logActivity, sendNotification, notifyOwner,
  generateUniqueId, generateTxnRef,
  authRouter, customerRouter };

  // ============================================================
// SABZIDUKAN — server.js  ARTIFACT 2 of 4
// Owner Routes Part 1: Dashboard · Managers · Employees · Customers
// Paste DIRECTLY after Artifact 1 (remove module.exports line from Art.1)
// ============================================================

// ============================================================
// OWNER ROUTES  —  /api/owner
// ============================================================
const ownerRouter = express.Router();
ownerRouter.use(verifyToken, isOwner);

// ============================================================
// [OWNER] DASHBOARD  —  Screen 07
// ENDPOINT: GET /api/owner/dashboard
// Returns: todaySales, cashCollected, creditGiven, paymentsReceived,
//          outstandingDues, commissionEarned, overdueCustomers, recentActivity
// ============================================================
ownerRouter.get('/dashboard', async (req, res) => {
  log('OWNER /dashboard - userId:', req.user.id);
  try {
    const today = new Date().toISOString().split('T')[0];
    log('OWNER /dashboard - today:', today);

    const [[sales]] = await db.query(
      `SELECT
         COUNT(*) AS totalTxns,
         COALESCE(SUM(total_amount),0)                                          AS totalSales,
         COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END),0) AS cashSales,
         COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END),0) AS creditSales
       FROM transactions WHERE DATE(created_at)=? AND is_return=0`, [today]
    );
    const [[dues]] = await db.query(
      `SELECT COALESCE(SUM(balance_due),0) AS totalDues
       FROM transactions WHERE status IN ('unpaid','partial') AND is_return=0`
    );
    const [[overdue]] = await db.query(
      `SELECT COUNT(DISTINCT COALESCE(customer_id,off_app_customer_id)) AS cnt
       FROM transactions
       WHERE status IN ('unpaid','partial') AND due_date IS NOT NULL
         AND due_date < CURDATE() AND is_return=0`
    );
    const [[commission]] = await db.query(
      `SELECT COALESCE(SUM(commission_amt),0) AS earned
       FROM vendor_payouts WHERE DATE(paid_at)=?`, [today]
    );
    const [[payments]] = await db.query(
      `SELECT COALESCE(SUM(amount),0) AS received
       FROM payments WHERE DATE(paid_at)=?`, [today]
    );
    const [recentActivity] = await db.query(
      `SELECT al.*, u.full_name AS performedByName
       FROM activity_log al
       JOIN users u ON u.id = al.performed_by
       ORDER BY al.performed_at DESC LIMIT 15`
    );

    log('OWNER /dashboard - todaySales:', sales.totalSales, '| overdueCustomers:', overdue.cnt);
    return res.json({
      success: true,
      data: {
        todaySales:       parseFloat(sales.totalSales   || 0),
        cashCollected:    parseFloat(sales.cashSales    || 0),
        creditGiven:      parseFloat(sales.creditSales  || 0),
        paymentsReceived: parseFloat(payments.received  || 0),
        outstandingDues:  parseFloat(dues.totalDues     || 0),
        commissionEarned: parseFloat(commission.earned  || 0),
        overdueCustomers: overdue.cnt,
        recentActivity,
      },
    });
  } catch (err) {
    logErr('OWNER /dashboard', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] MANAGERS  —  Screens 08, 09, 10
// ENDPOINTS:
//   GET    /api/owner/managers              — list all managers
//   GET    /api/owner/managers/:id          — manager detail + employees + salary + activity
//   POST   /api/owner/managers              — add new manager
//   PUT    /api/owner/managers/:id          — edit manager
//   DELETE /api/owner/managers/:id          — soft-remove manager
//   PATCH  /api/owner/managers/:id/toggle-active  — activate/deactivate
// ============================================================

// ── GET /api/owner/managers ───────────────────────────────────
ownerRouter.get('/managers', async (req, res) => {
  log('OWNER /managers - userId:', req.user.id);
  try {
    const [managers] = await db.query(
      `SELECT u.*,
         (SELECT COUNT(*) FROM users e WHERE e.manager_id=u.id AND e.role='employee') AS employeeCount,
         (SELECT COALESCE(SUM(t.total_amount),0) FROM transactions t
          WHERE t.recorded_by=u.id AND t.is_return=0)                                 AS totalSales,
         (SELECT monthly_amount FROM salaries s WHERE s.user_id=u.id
          ORDER BY s.id DESC LIMIT 1)                                                  AS currentSalary,
         (SELECT COUNT(*) FROM transactions t WHERE t.recorded_by=u.id AND t.is_return=0) AS totalTransactions
       FROM users u WHERE u.role='manager' ORDER BY u.created_at DESC`
    );
    log('OWNER /managers - found:', managers.length);
    return res.json({ success: true, data: managers });
  } catch (err) {
    logErr('OWNER /managers GET', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/managers/:id ──────────────────────────────
// Returns: manager, employees, activityLog, salaryHistory,
//          currentSalary, txnStats (with totalTransactions, transactionsThisMonth, totalSalaryPaid)
ownerRouter.get('/managers/:id', async (req, res) => {
  log('OWNER /managers/:id - managerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[manager]] = await db.query(
      `SELECT * FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!manager)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    const [employees] = await db.query(
      `SELECT u.*,
         (SELECT monthly_amount FROM salaries s WHERE s.user_id=u.id ORDER BY s.id DESC LIMIT 1) AS currentSalary
       FROM users u WHERE u.manager_id=? AND u.role='employee'`, [id]
    );
    const [activityLog] = await db.query(
      `SELECT * FROM activity_log WHERE performed_by=? ORDER BY performed_at DESC LIMIT 100`, [id]
    );
    const [salaryHistory] = await db.query(
      `SELECT sp.*, u.full_name AS paidByName
       FROM salary_payments sp JOIN users u ON u.id=sp.paid_by
       WHERE sp.user_id=? ORDER BY sp.paid_at DESC`, [id]
    );
    const [[currentSalary]] = await db.query(
      `SELECT * FROM salaries WHERE user_id=? ORDER BY effective_from DESC LIMIT 1`, [id]
    );

    // Extended txnStats: totalTransactions, transactionsThisMonth, totalSalaryPaid
    const [[txnStats]] = await db.query(
      `SELECT
         COUNT(*) AS totalTransactions,
         COALESCE(SUM(total_amount),0)                                          AS totalAmount,
         COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END),0) AS cashTotal,
         COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END),0) AS creditTotal,
         COUNT(CASE WHEN YEAR(created_at)=YEAR(NOW()) AND MONTH(created_at)=MONTH(NOW())
           THEN 1 END)                                                           AS transactionsThisMonth
       FROM transactions WHERE recorded_by=? AND is_return=0`, [id]
    );
    const [[salarySum]] = await db.query(
      `SELECT COALESCE(SUM(amount),0) AS totalSalaryPaid
       FROM salary_payments WHERE user_id=?`, [id]
    );

    log('OWNER /managers/:id - manager:', manager.full_name, '| totalTxns:', txnStats.totalTransactions);
    return res.json({
      success: true,
      data: {
        manager,
        employees,
        activityLog,
        salaryHistory,
        currentSalary,
        txnStats: {
          ...txnStats,
          totalSalaryPaid:       parseFloat(salarySum.totalSalaryPaid || 0),
          transactionsThisMonth: txnStats.transactionsThisMonth || 0,
        },
      },
    });
  } catch (err) {
    logErr('OWNER /managers/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/managers ──────────────────────────────────
ownerRouter.post('/managers', async (req, res) => {
  log('OWNER POST /managers - body:', req.body);
  try {
    const { fullName, phone, password, nickname, salary } = req.body;
    if (!fullName || !phone || !password)
      return res.status(400).json({ success: false, message: 'Name, phone, and password required' });

    const [[exists]] = await db.query('SELECT id FROM users WHERE phone=?', [phone]);
    if (exists)
      return res.status(400).json({ success: false, message: 'Phone already registered' });

    const uniqueId  = await generateUniqueId('manager');
    const [result]  = await db.query(
      `INSERT INTO users (unique_id,full_name,phone,nickname,password,role,added_by,is_active)
       VALUES (?,?,?,?,?,'manager',?,1)`,
      [uniqueId, fullName, phone, nickname || null, await bcrypt.hash(password, 10), req.user.id]
    );
    const managerId = result.insertId;

    if (salary)
      await db.query(
        `INSERT INTO salaries (user_id,monthly_amount,effective_from,set_by) VALUES (?,?,CURDATE(),?)`,
        [managerId, salary, req.user.id]
      );

    await logActivity({
      performedBy: req.user.id, actionType: 'manager_added',
      recordType: 'users', recordId: managerId,
      newValues: { uniqueId, fullName, phone },
      description: `Manager ${fullName} (${uniqueId}) added`,
    });

    log('OWNER POST /managers SUCCESS - managerId:', managerId, 'uniqueId:', uniqueId);
    return res.status(201).json({
      success: true, message: 'Manager added',
      data: { id: managerId, uniqueId, fullName, phone },
    });
  } catch (err) {
    logErr('OWNER POST /managers', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/managers/:id ───────────────────────────────
ownerRouter.put('/managers/:id', async (req, res) => {
  log('OWNER PUT /managers/:id - managerId:', req.params.id, '| body:', req.body);
  try {
    const { id } = req.params;
    const { fullName, phone, nickname, salary, password } = req.body;
    const [[old]] = await db.query(
      `SELECT * FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!old)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    await db.query(
      `UPDATE users SET full_name=?,phone=?,nickname=?,updated_at=NOW() WHERE id=?`,
      [fullName || old.full_name, phone || old.phone, nickname ?? old.nickname, id]
    );

    // Optionally update password
    if (password && password.trim().length >= 6) {
      const hashed = await bcrypt.hash(password.trim(), 10);
      await db.query(`UPDATE users SET password=? WHERE id=?`, [hashed, id]);
      log('OWNER PUT /managers/:id - password updated for manager:', id);
    }

    if (salary)
      await db.query(
        `INSERT INTO salaries (user_id,monthly_amount,effective_from,set_by) VALUES (?,?,CURDATE(),?)`,
        [id, salary, req.user.id]
      );

    await logActivity({
      performedBy: req.user.id, actionType: 'manager_edited',
      recordType: 'users', recordId: id,
      oldValues: { fullName: old.full_name, phone: old.phone },
      newValues: { fullName, phone, nickname, salary },
      description: `Manager ${old.full_name} updated by owner`,
    });
    await notifyOwner({
      type: 'owner_alert',
      title: `Manager ${old.full_name} record edited`,
      body: `Owner edited manager: ${old.full_name}`,
      relatedRecordType: 'users', relatedRecordId: id,
    });

    log('OWNER PUT /managers/:id SUCCESS - manager:', old.full_name);
    return res.json({ success: true, message: 'Manager updated' });
  } catch (err) {
    logErr('OWNER PUT /managers/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── DELETE /api/owner/managers/:id ───────────────────────────
ownerRouter.delete('/managers/:id', async (req, res) => {
  log('OWNER DELETE /managers/:id - managerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[manager]] = await db.query(
      `SELECT * FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!manager)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    await db.query(
      `UPDATE users SET is_active=0,removed_at=NOW(),removed_by=? WHERE id=?`,
      [req.user.id, id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'manager_removed',
      recordType: 'users', recordId: id,
      description: `Manager ${manager.full_name} removed. Records retained.`,
    });
    log('OWNER DELETE /managers/:id SUCCESS - manager:', manager.full_name);
    return res.json({ success: true, message: 'Manager deactivated. Records retained.' });
  } catch (err) {
    logErr('OWNER DELETE /managers/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PATCH /api/owner/managers/:id/toggle-active ──────────────
ownerRouter.patch('/managers/:id/toggle-active', async (req, res) => {
  log('OWNER PATCH /managers/:id/toggle-active - managerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[manager]] = await db.query(
      `SELECT id, full_name, is_active FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!manager)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    const newStatus = manager.is_active ? 0 : 1;
    await db.query(`UPDATE users SET is_active=?,updated_at=NOW() WHERE id=?`, [newStatus, id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'manager_edited',
      recordType: 'users', recordId: id,
      oldValues: { is_active: manager.is_active },
      newValues: { is_active: newStatus },
      description: `Manager ${manager.full_name} ${newStatus ? 'activated' : 'deactivated'}`,
    });
    log('OWNER PATCH toggle-active - manager:', manager.full_name, '-> is_active:', newStatus);
    return res.json({
      success: true,
      message: `Manager ${newStatus ? 'activated' : 'deactivated'}`,
      is_active: newStatus,
    });
  } catch (err) {
    logErr('OWNER PATCH /managers/:id/toggle-active', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] EMPLOYEES  —  Screens 11, 12
// ENDPOINTS:
//   GET /api/owner/employees          — list all employees (optional ?managerId=)
//   GET /api/owner/employees/:id      — employee detail + salary history
// ============================================================

// ── GET /api/owner/employees ──────────────────────────────────
ownerRouter.get('/employees', async (req, res) => {
  log('OWNER /employees - query:', req.query);
  try {
    const { managerId } = req.query;
    let q = `
      SELECT u.*, m.full_name AS managerName,
        (SELECT monthly_amount FROM salaries s WHERE s.user_id=u.id ORDER BY s.id DESC LIMIT 1) AS currentSalary
      FROM users u
      LEFT JOIN users m ON m.id=u.manager_id
      WHERE u.role='employee'`;
    const params = [];
    if (managerId) { q += ' AND u.manager_id=?'; params.push(managerId); }
    q += ' ORDER BY u.is_active DESC, u.created_at DESC';
    const [employees] = await db.query(q, params);
    log('OWNER /employees - found:', employees.length);
    return res.json({ success: true, data: employees });
  } catch (err) {
    logErr('OWNER /employees', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/employees/:id ─────────────────────────────
ownerRouter.get('/employees/:id', async (req, res) => {
  log('OWNER /employees/:id - employeeId:', req.params.id);
  try {
    const { id } = req.params;
    const [[employee]] = await db.query(
      `SELECT u.*, m.full_name AS managerName
       FROM users u LEFT JOIN users m ON m.id=u.manager_id
       WHERE u.id=? AND u.role='employee'`, [id]
    );
    if (!employee)
      return res.status(404).json({ success: false, message: 'Employee not found' });

    const [salaryHistory] = await db.query(
      `SELECT sp.*, u.full_name AS paidByName
       FROM salary_payments sp JOIN users u ON u.id=sp.paid_by
       WHERE sp.user_id=? ORDER BY sp.paid_at DESC`, [id]
    );
    const [[currentSalary]] = await db.query(
      `SELECT * FROM salaries WHERE user_id=? ORDER BY id DESC LIMIT 1`, [id]
    );
    log('OWNER /employees/:id - employee:', employee.full_name);
    return res.json({ success: true, data: { employee, salaryHistory, currentSalary } });
  } catch (err) {
    logErr('OWNER /employees/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] CUSTOMERS  —  Screens 13, 14
// CRITICAL ORDER: /customers/search MUST come before /customers/:id
// ENDPOINTS:
//   GET   /api/owner/customers/search           — quick search (q param)
//   GET   /api/owner/customers                  — full list (search, filter)
//   GET   /api/owner/customers/:id              — customer detail + purchases + payments + returns
//   PUT   /api/owner/customers/:id              — edit customer fields
//   PATCH /api/owner/customers/:id/toggle-active — activate/deactivate
//   POST  /api/owner/customers/:id/payment      — record payment (auto-applies to oldest txns)
//   GET   /api/owner/customers/:id/receipt      — dues receipt
//   GET   /api/owner/customers/:id/payments     — payment history
//   GET   /api/owner/customers/:id/transactions — transaction history (filters: type,status,from,to)
//   GET   /api/owner/customers/:id/stats        — aggregated stats
// ============================================================

// ── GET /api/owner/customers/search  ← MUST be before /:id ──
ownerRouter.get('/customers/search', async (req, res) => {
  log('OWNER /customers/search - q:', req.query.q);
  try {
    const { q } = req.query;
    if (!q || q.length < 2) return res.json({ success: true, data: [] });
    const s = `%${q}%`;
    const [customers] = await db.query(
      `SELECT id, unique_id, full_name, phone, nickname, role
       FROM users
       WHERE role IN ('customer','customer_vendor') AND is_active=1
         AND (full_name LIKE ? OR phone LIKE ? OR unique_id LIKE ? OR nickname LIKE ?)
       LIMIT 15`,
      [s,s,s,s]
    );
    log('OWNER /customers/search - found:', customers.length);
    return res.json({ success: true, data: customers });
  } catch (err) {
    logErr('OWNER /customers/search', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/customers ──────────────────────────────────
ownerRouter.get('/customers', async (req, res) => {
  log('OWNER /customers - query:', req.query);
  try {
    const { search, filter } = req.query;
    let q = `
      SELECT u.*,
        COALESCE(SUM(CASE WHEN t.status IN ('unpaid','partial') THEN t.balance_due ELSE 0 END),0) AS outstandingBalance,
        MAX(t.created_at)  AS lastTxnDate,
        MIN(CASE WHEN t.status IN ('unpaid','partial') AND t.due_date IS NOT NULL
          THEN t.due_date END)                                                                       AS nearestDueDate,
        MAX(CASE WHEN t.due_date < CURDATE() AND t.status IN ('unpaid','partial')
          THEN 1 ELSE 0 END)                                                                         AS isOverdue,
        (SELECT COUNT(*) FROM transactions t2
         WHERE t2.customer_id=u.id AND t2.is_return=0)                                              AS totalPurchases
      FROM users u
      LEFT JOIN transactions t ON t.customer_id=u.id AND t.is_return=0
      WHERE u.role IN ('customer','customer_vendor')`;
    const params = [];

    if (search) {
      q += ' AND (u.full_name LIKE ? OR u.unique_id LIKE ? OR u.phone LIKE ? OR u.nickname LIKE ?)';
      const s = `%${search}%`;
      params.push(s,s,s,s);
    }
    q += ' GROUP BY u.id';
    if (filter === 'Overdue' || filter === 'overdue') q += ' HAVING isOverdue=1';
    if (filter === 'Clear'   || filter === 'clear')   q += ' HAVING outstandingBalance=0';
    q += ' ORDER BY isOverdue DESC, outstandingBalance DESC, u.full_name ASC';

    const [customers] = await db.query(q, params);
    log('OWNER /customers - found:', customers.length, '| filter:', filter);
    return res.json({
      success: true,
      data: customers.map(c => ({
        ...c,
        isOverdue:          Boolean(c.isOverdue),
        outstandingBalance: parseFloat(c.outstandingBalance || 0),
      })),
    });
  } catch (err) {
    logErr('OWNER /customers GET', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/customers/:id ─────────────────────────────
ownerRouter.get('/customers/:id', async (req, res) => {
  log('OWNER /customers/:id - customerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[customer]] = await db.query(
      `SELECT u.*,
         COALESCE((SELECT SUM(t.balance_due) FROM transactions t
           WHERE t.customer_id=u.id AND t.status IN ('unpaid','partial')
             AND t.is_return=0), 0)                                                    AS outstandingBalance,
         (SELECT MIN(t.due_date) FROM transactions t
          WHERE t.customer_id=u.id AND t.status IN ('unpaid','partial')
            AND t.due_date IS NOT NULL)                                                AS nearestDueDate,
         EXISTS(SELECT 1 FROM transactions t
           WHERE t.customer_id=u.id AND t.status IN ('unpaid','partial')
             AND t.due_date IS NOT NULL AND t.due_date < CURDATE())                   AS isOverdue,
         (SELECT COUNT(*) FROM transactions t WHERE t.customer_id=u.id AND t.is_return=0) AS totalPurchases,
         (SELECT COALESCE(SUM(t.total_amount),0) FROM transactions t
          WHERE t.customer_id=u.id AND t.is_return=0)                                 AS totalBought,
         (SELECT COALESCE(SUM(p.amount),0) FROM payments p WHERE p.customer_id=u.id)  AS totalPaid
       FROM users u
       WHERE u.id=? AND u.role IN ('customer','customer_vendor')`, [id]
    );
    if (!customer)
      return res.status(404).json({ success: false, message: 'Customer not found' });

    const [purchases] = await db.query(
      `SELECT t.*, u.full_name AS recordedByName,
         GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg @ Rs',ti.price_per_kg)
           SEPARATOR ' | ') AS itemsSummary
       FROM transactions t
       JOIN users u ON u.id=t.recorded_by
       LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
       WHERE t.customer_id=? AND t.is_return=0
       GROUP BY t.id ORDER BY t.created_at DESC LIMIT 50`, [id]
    );
    const [payments] = await db.query(
      `SELECT p.*, u.full_name AS receivedByName
       FROM payments p JOIN users u ON u.id=p.received_by
       WHERE p.customer_id=? ORDER BY p.paid_at DESC LIMIT 50`, [id]
    );
    const [returns] = await db.query(
      `SELECT t.*, u.full_name AS recordedByName,
         GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg') SEPARATOR ', ') AS itemsSummary
       FROM transactions t
       JOIN users u ON u.id=t.recorded_by
       LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
       WHERE t.customer_id=? AND t.is_return=1
       GROUP BY t.id ORDER BY t.created_at DESC LIMIT 20`, [id]
    );

    log('OWNER /customers/:id - customer:', customer.full_name, '| purchases:', purchases.length);
    return res.json({
      success: true,
      data: {
        customer: {
          ...customer,
          isOverdue:          Boolean(customer.isOverdue),
          outstandingBalance: parseFloat(customer.outstandingBalance || 0),
        },
        purchases, payments, returns,
      },
    });
  } catch (err) {
    logErr('OWNER /customers/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/customers/:id ─────────────────────────────
ownerRouter.put('/customers/:id', async (req, res) => {
  log('OWNER PUT /customers/:id - customerId:', req.params.id, '| body:', req.body);
  try {
    const { id } = req.params;
    const { full_name, phone, nickname, is_active } = req.body;
    const [[old]] = await db.query(
      `SELECT full_name,phone,nickname,is_active FROM users
       WHERE id=? AND role IN ('customer','customer_vendor')`, [id]
    );
    if (!old)
      return res.status(404).json({ success: false, message: 'Customer not found' });

    const fields = {};
    if (full_name !== undefined) fields.full_name = full_name;
    if (phone     !== undefined) fields.phone     = phone;
    if (nickname  !== undefined) fields.nickname  = nickname;
    if (is_active !== undefined) fields.is_active = is_active;
    if (!Object.keys(fields).length)
      return res.status(400).json({ success: false, message: 'No fields to update' });

    const setClauses = Object.keys(fields).map(k => `${k}=?`).join(', ');
    await db.query(
      `UPDATE users SET ${setClauses}, updated_at=NOW() WHERE id=?`,
      [...Object.values(fields), id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'customer_edited',
      recordType: 'users', recordId: id,
      oldValues: old, newValues: fields,
      description: `Owner edited customer #${id}`,
    });
    log('OWNER PUT /customers/:id SUCCESS - customerId:', id);
    return res.json({ success: true, message: 'Customer updated successfully' });
  } catch (err) {
    logErr('OWNER PUT /customers/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PATCH /api/owner/customers/:id/toggle-active ─────────────
ownerRouter.patch('/customers/:id/toggle-active', async (req, res) => {
  log('OWNER PATCH /customers/:id/toggle-active - customerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[user]] = await db.query(
      `SELECT id, full_name, is_active FROM users
       WHERE id=? AND role IN ('customer','customer_vendor')`, [id]
    );
    if (!user)
      return res.status(404).json({ success: false, message: 'Customer not found' });

    const newStatus = user.is_active ? 0 : 1;
    await db.query(`UPDATE users SET is_active=?,updated_at=NOW() WHERE id=?`, [newStatus, id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'customer_edited',
      recordType: 'users', recordId: id,
      oldValues: { is_active: user.is_active },
      newValues: { is_active: newStatus },
      description: `Customer ${user.full_name} ${newStatus ? 'activated' : 'deactivated'}`,
    });
    log('OWNER PATCH toggle-active - customer:', user.full_name, '-> is_active:', newStatus);
    return res.json({
      success: true,
      message: `Customer ${newStatus ? 'activated' : 'deactivated'}`,
      is_active: newStatus,
    });
  } catch (err) {
    logErr('OWNER PATCH /customers/:id/toggle-active', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/customers/:id/payment ─────────────────────
ownerRouter.post('/customers/:id/payment', async (req, res) => {
  log('OWNER POST /customers/:id/payment - customerId:', req.params.id, '| body:', req.body);
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const { id } = req.params;
    const { amount, notes } = req.body;
    if (!amount || parseFloat(amount) <= 0)
      return res.status(400).json({ success: false, message: 'Invalid amount' });

    const payAmount     = parseFloat(amount);
    const [[balRow]]    = await conn.query(
      `SELECT COALESCE(SUM(balance_due),0) AS total
       FROM transactions WHERE customer_id=? AND status IN ('unpaid','partial') AND is_return=0`, [id]
    );
    const balanceBefore = parseFloat(balRow.total);
    let remaining       = payAmount;

    log('OWNER payment - balanceBefore:', balanceBefore, '| payAmount:', payAmount);

    const [txns] = await conn.query(
      `SELECT id, balance_due FROM transactions
       WHERE customer_id=? AND status IN ('unpaid','partial') AND is_return=0
       ORDER BY created_at ASC`, [id]
    );
    for (const txn of txns) {
      if (remaining <= 0) break;
      const due = parseFloat(txn.balance_due);
      if (remaining >= due) {
        await conn.query(
          `UPDATE transactions SET amount_paid=amount_paid+?,balance_due=0,status='paid' WHERE id=?`,
          [due, txn.id]
        );
        remaining -= due;
      } else {
        await conn.query(
          `UPDATE transactions SET amount_paid=amount_paid+?,balance_due=balance_due-?,status='partial' WHERE id=?`,
          [remaining, remaining, txn.id]
        );
        remaining = 0;
      }
    }

    const balanceAfter = Math.max(0, balanceBefore - payAmount);
    const [payResult]  = await conn.query(
      `INSERT INTO payments (customer_id,amount,balance_before,balance_after,received_by,notes)
       VALUES (?,?,?,?,?,?)`,
      [id, payAmount, balanceBefore, balanceAfter, req.user.id, notes || null]
    );
    await conn.query(
      `INSERT INTO activity_log
         (performed_by,action_type,record_type,record_id,description,new_values)
       VALUES (?,'payment_received','payments',?,?,?)`,
      [req.user.id, id,
       `Owner recorded payment of Rs ${payAmount} for customer #${id}`,
       JSON.stringify({ amount: payAmount, balance_before: balanceBefore, balance_after: balanceAfter })]
    );
    await conn.query(
      `INSERT INTO notifications (recipient_id,type,title,body,related_record_type,related_record_id)
       VALUES (?,'payment_received','Payment Received',?,'payments',?)`,
      [id,
       `Your payment of Rs ${payAmount} has been recorded. Remaining balance: Rs ${balanceAfter}`,
       payResult.insertId]
    );

    await conn.commit();
    log('OWNER POST /customers/:id/payment SUCCESS - balanceBefore:', balanceBefore, '-> balanceAfter:', balanceAfter);
    return res.json({
      success: true, message: 'Payment recorded successfully',
      data: { balance_before: balanceBefore, balance_after: balanceAfter, amount_applied: payAmount },
    });
  } catch (err) {
    await conn.rollback();
    logErr('OWNER POST /customers/:id/payment', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  } finally { conn.release(); }
});

// ── GET /api/owner/customers/:id/receipt ─────────────────────
ownerRouter.get('/customers/:id/receipt', async (req, res) => {
  log('OWNER /customers/:id/receipt - customerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[customer]] = await db.query(
      `SELECT u.id,u.unique_id,u.full_name,u.phone,u.nickname,
         COALESCE((SELECT SUM(t.balance_due) FROM transactions t
           WHERE t.customer_id=u.id AND t.status IN ('unpaid','partial')
             AND t.is_return=0), 0) AS outstandingBalance
       FROM users u WHERE u.id=?`, [id]
    );
    if (!customer)
      return res.status(404).json({ success: false, message: 'Not found' });

    const [[lastPay]]  = await db.query(
      `SELECT amount,paid_at FROM payments WHERE customer_id=? ORDER BY paid_at DESC LIMIT 1`, [id]
    );
    const [unpaidTxns] = await db.query(
      `SELECT t.txn_ref,t.type,t.total_amount,t.balance_due,t.due_date,t.created_at,
         GROUP_CONCAT(ti.vegetable_name ORDER BY ti.id SEPARATOR ', ') AS items
       FROM transactions t
       LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
       WHERE t.customer_id=? AND t.status IN ('unpaid','partial') AND t.is_return=0
       GROUP BY t.id ORDER BY t.due_date ASC`, [id]
    );
    const [[shop]] = await db.query(
      `SELECT shop_name,phone,address FROM shop_settings WHERE id=1`
    );
    return res.json({
      success: true,
      data: {
        customer, last_payment: lastPay || null,
        unpaid_transactions: unpaidTxns,
        shop: shop || {}, generated_at: new Date().toISOString(),
      },
    });
  } catch (err) {
    logErr('OWNER /customers/:id/receipt', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/customers/:id/payments ────────────────────
ownerRouter.get('/customers/:id/payments', async (req, res) => {
  log('OWNER /customers/:id/payments - customerId:', req.params.id, '| query:', req.query);
  try {
    const { id } = req.params;
    const { from, to } = req.query;
    let q = `SELECT p.*, u.full_name AS receivedByName
             FROM payments p JOIN users u ON u.id=p.received_by
             WHERE p.customer_id=?`;
    const params = [id];
    if (from) { q += ' AND DATE(p.paid_at)>=?'; params.push(from); }
    if (to)   { q += ' AND DATE(p.paid_at)<=?'; params.push(to); }
    q += ' ORDER BY p.paid_at DESC';
    const [payments] = await db.query(q, params);
    const [[bal]] = await db.query(
      `SELECT COALESCE(SUM(balance_due),0) AS total
       FROM transactions WHERE customer_id=? AND status IN ('unpaid','partial') AND is_return=0`, [id]
    );
    log('OWNER /customers/:id/payments - found:', payments.length);
    return res.json({ success: true, data: payments, outstandingBalance: parseFloat(bal.total) });
  } catch (err) {
    logErr('OWNER /customers/:id/payments', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/customers/:id/transactions ────────────────
ownerRouter.get('/customers/:id/transactions', async (req, res) => {
  log('OWNER /customers/:id/transactions - customerId:', req.params.id, '| query:', req.query);
  try {
    const { id } = req.params;
    const { type, status, from, to, isReturn } = req.query;
    let q = `
      SELECT t.*, u.full_name AS recordedByName,
        GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg @ Rs',ti.price_per_kg)
          SEPARATOR ' | ') AS itemsSummary
      FROM transactions t
      JOIN users u ON u.id=t.recorded_by
      LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
      WHERE t.customer_id=?`;
    const params = [id];

    if (isReturn !== undefined) { q += ' AND t.is_return=?';             params.push(isReturn === 'true' ? 1 : 0); }
    if (type)   { q += ' AND t.type=?';              params.push(type); }
    if (status) { q += ' AND t.status=?';            params.push(status); }
    if (from)   { q += ' AND DATE(t.created_at)>=?'; params.push(from); }
    if (to)     { q += ' AND DATE(t.created_at)<=?'; params.push(to); }
    q += ' GROUP BY t.id ORDER BY t.created_at DESC';

    const [txns] = await db.query(q, params);
    log('OWNER /customers/:id/transactions - found:', txns.length);
    return res.json({ success: true, data: txns });
  } catch (err) {
    logErr('OWNER /customers/:id/transactions', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/customers/:id/stats ───────────────────────
ownerRouter.get('/customers/:id/stats', async (req, res) => {
  log('OWNER /customers/:id/stats - customerId:', req.params.id);
  try {
    const { id } = req.params;
    const [[stats]] = await db.query(
      `SELECT
         COUNT(*)                                                                          AS totalTransactions,
         COALESCE(SUM(CASE WHEN is_return=0 THEN total_amount ELSE 0 END),0)              AS totalPurchaseAmount,
         COALESCE(SUM(CASE WHEN type='cash'   AND is_return=0 THEN total_amount ELSE 0 END),0) AS cashPurchases,
         COALESCE(SUM(CASE WHEN type='credit' AND is_return=0 THEN total_amount ELSE 0 END),0) AS creditPurchases,
         COALESCE(SUM(CASE WHEN status IN ('unpaid','partial') AND is_return=0
           THEN balance_due ELSE 0 END),0)                                                AS outstandingBalance,
         COALESCE(SUM(CASE WHEN is_return=1 THEN total_amount ELSE 0 END),0)              AS totalReturns,
         MAX(created_at)                                                                   AS lastPurchaseDate,
         COUNT(CASE WHEN status IN ('unpaid','partial') AND is_return=0 THEN 1 END)       AS unpaidCount,
         MAX(CASE WHEN due_date < CURDATE() AND status IN ('unpaid','partial')
           THEN 1 ELSE 0 END)                                                             AS isOverdue
       FROM transactions WHERE customer_id=?`, [id]
    );
    const [[payStats]] = await db.query(
      `SELECT
         COALESCE(SUM(amount),0) AS totalPaid,
         COUNT(*)                AS paymentCount,
         MAX(paid_at)            AS lastPaymentDate
       FROM payments WHERE customer_id=?`, [id]
    );
    return res.json({
      success: true,
      data: { ...stats, ...payStats, isOverdue: Boolean(stats.isOverdue) },
    });
  } catch (err) {
    logErr('OWNER /customers/:id/stats', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SABZIDUKAN — server.js  ARTIFACT 3 of 4
// Owner Routes Part 2: Off-App · Sales · Vendors · Reports
//                      Activity · Commission · Settings
//                      Notifications · Salary · Vegetables
// Paste DIRECTLY after Artifact 2
// ============================================================

// ============================================================
// [OWNER] OFF-APP CREDIT CUSTOMERS  —  Screens 15, 16
// ENDPOINTS:
//   GET  /api/owner/offapp              — list all (optional ?search=)
//   GET  /api/owner/offapp/:id          — detail + transactions + payments
//   POST /api/owner/offapp              — add new off-app customer
//   PUT  /api/owner/offapp/:id          — edit off-app customer info
//   POST /api/owner/offapp/:id/payment  — record payment (reduces balance_due)
// ============================================================

// ── GET /api/owner/offapp ─────────────────────────────────────
ownerRouter.get('/offapp', async (req, res) => {
  log('OWNER /offapp - query:', req.query);
  try {
    const { search } = req.query;
    let q = `
      SELECT o.*, u.full_name AS recordedByName
      FROM off_app_customers o
      JOIN users u ON u.id=o.recorded_by
      WHERE 1=1`;
    const params = [];

    if (search && search.length >= 2) {
      q += ` AND (o.full_name LIKE ? OR o.phone LIKE ? OR o.nickname LIKE ? OR o.area_reference LIKE ?)`;
      const s = `%${search}%`;
      params.push(s, s, s, s);
    }
    q += ' ORDER BY o.balance_due DESC, o.created_at DESC';

    const [customers] = await db.query(q, params);
    log('OWNER /offapp - found:', customers.length, '| search:', search);
    return res.json({ success: true, data: customers });
  } catch (err) {
    logErr('OWNER /offapp GET', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/offapp/:id ─────────────────────────────────
ownerRouter.get('/offapp/:id', async (req, res) => {
  log('OWNER /offapp/:id - offAppId:', req.params.id);
  try {
    const { id } = req.params;
    const [[customer]] = await db.query(
      'SELECT * FROM off_app_customers WHERE id=?', [id]
    );
    if (!customer)
      return res.status(404).json({ success: false, message: 'Record not found' });

    const [transactions] = await db.query(
      `SELECT t.*, u.full_name AS recordedByName,
         GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg @ Rs',ti.price_per_kg)
           SEPARATOR ' | ') AS itemsSummary
       FROM transactions t
       JOIN users u ON u.id=t.recorded_by
       LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
       WHERE t.off_app_customer_id=?
       GROUP BY t.id ORDER BY t.created_at DESC`, [id]
    );
    const [payments] = await db.query(
      `SELECT p.*, u.full_name AS receivedByName
       FROM payments p JOIN users u ON u.id=p.received_by
       WHERE p.off_app_customer_id=? ORDER BY p.paid_at DESC`, [id]
    );
    log('OWNER /offapp/:id - customer:', customer.full_name);
    return res.json({ success: true, data: { customer, transactions, payments } });
  } catch (err) {
    logErr('OWNER /offapp/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/offapp ────────────────────────────────────
ownerRouter.post('/offapp', async (req, res) => {
  log('OWNER POST /offapp - body:', req.body);
  try {
    const { fullName, phone, nickname, areaReference, totalCredit, dueDate, notes } = req.body;
    if (!fullName)
      return res.status(400).json({ success: false, message: 'Full name is required' });

    const [result] = await db.query(
      `INSERT INTO off_app_customers
         (full_name,phone,nickname,area_reference,total_credit,balance_due,due_date,notes,recorded_by)
       VALUES (?,?,?,?,?,?,?,?,?)`,
      [fullName, phone || null, nickname || null, areaReference || null,
       totalCredit || 0, totalCredit || 0, dueDate || null, notes || null, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'off_app_customer_added',
      recordType: 'off_app_customers', recordId: result.insertId,
      description: `Off-app customer ${fullName} added by owner`,
    });
    log('OWNER POST /offapp SUCCESS - id:', result.insertId, '| name:', fullName);
    return res.status(201).json({ success: true, message: 'Off-app customer added', id: result.insertId });
  } catch (err) {
    logErr('OWNER POST /offapp', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/offapp/:id ─────────────────────────────────
ownerRouter.put('/offapp/:id', async (req, res) => {
  log('OWNER PUT /offapp/:id - offAppId:', req.params.id, '| body:', req.body);
  try {
    const { id } = req.params;
    const { fullName, phone, nickname, areaReference, dueDate, notes, status } = req.body;
    const [[old]] = await db.query('SELECT * FROM off_app_customers WHERE id=?', [id]);
    if (!old)
      return res.status(404).json({ success: false, message: 'Not found' });

    await db.query(
      `UPDATE off_app_customers
       SET full_name=?,phone=?,nickname=?,area_reference=?,due_date=?,notes=?,status=?,last_updated_by=?,updated_at=NOW()
       WHERE id=?`,
      [fullName || old.full_name, phone ?? old.phone, nickname ?? old.nickname,
       areaReference ?? old.area_reference, dueDate ?? old.due_date,
       notes ?? old.notes, status || old.status, req.user.id, id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'off_app_customer_updated',
      recordType: 'off_app_customers', recordId: id,
      description: `Off-app customer ${old.full_name} updated by owner`,
    });
    log('OWNER PUT /offapp/:id SUCCESS - id:', id);
    return res.json({ success: true, message: 'Updated successfully' });
  } catch (err) {
    logErr('OWNER PUT /offapp/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/offapp/:id/payment ───────────────────────
ownerRouter.post('/offapp/:id/payment', async (req, res) => {
  log('OWNER POST /offapp/:id/payment - offAppId:', req.params.id, '| body:', req.body);
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const { id } = req.params;
    const { amount, notes } = req.body;
    if (!amount || parseFloat(amount) <= 0)
      return res.status(400).json({ success: false, message: 'Invalid amount' });

    const payAmt       = parseFloat(amount);
    const [[customer]] = await conn.query('SELECT * FROM off_app_customers WHERE id=?', [id]);
    if (!customer)
      return res.status(404).json({ success: false, message: 'Not found' });

    const balBefore = parseFloat(customer.balance_due);
    const balAfter  = Math.max(0, balBefore - payAmt);

    await conn.query(
      `UPDATE off_app_customers SET total_paid=total_paid+?,balance_due=?,status=?,last_updated_by=?,updated_at=NOW() WHERE id=?`,
      [payAmt, balAfter, balAfter <= 0 ? 'settled' : 'active', req.user.id, id]
    );
    await conn.query(
      `INSERT INTO payments (off_app_customer_id,amount,balance_before,balance_after,received_by,notes)
       VALUES (?,?,?,?,?,?)`,
      [id, payAmt, balBefore, balAfter, req.user.id, notes || null]
    );
    await conn.query(
      `INSERT INTO activity_log (performed_by,action_type,record_type,record_id,description)
       VALUES (?,'payment_received','off_app_customers',?,?)`,
      [req.user.id, id, `Owner recorded Rs ${payAmt} payment for off-app customer ${customer.full_name}`]
    );

    await conn.commit();
    log('OWNER POST /offapp/:id/payment SUCCESS - balBefore:', balBefore, '-> balAfter:', balAfter);
    return res.json({
      success: true, message: 'Payment recorded',
      data: { balance_before: balBefore, balance_after: balAfter },
    });
  } catch (err) {
    await conn.rollback();
    logErr('OWNER POST /offapp/:id/payment', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  } finally { conn.release(); }
});

// ============================================================
// [OWNER] ALL SALES  —  Screen 17
// ENDPOINT: GET /api/owner/sales
// Filters: from, to, type, managerId, search, isReturn, vegetable, status
// ============================================================
ownerRouter.get('/sales', async (req, res) => {
  log('OWNER /sales - query:', req.query);
  try {
    const { from, to, type, managerId, search, isReturn, status } = req.query;
    let q = `
      SELECT t.*,
        COALESCE(u.full_name,'Walk-in') AS customerName,
        m.full_name AS recordedByName,
        GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg')
          SEPARATOR ', ') AS itemsSummary
      FROM transactions t
      LEFT JOIN users u ON u.id=t.customer_id
      JOIN  users m ON m.id=t.recorded_by
      LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
      WHERE 1=1`;
    const params = [];

    if (isReturn !== undefined) { q += ' AND t.is_return=?';             params.push(isReturn === 'true' ? 1 : 0); }
    if (from)                   { q += ' AND DATE(t.created_at)>=?';     params.push(from); }
    if (to)                     { q += ' AND DATE(t.created_at)<=?';     params.push(to); }
    if (type)                   { q += ' AND t.type=?';                  params.push(type); }
    if (status)                 { q += ' AND t.status=?';                params.push(status); }
    if (managerId)              { q += ' AND t.recorded_by=?';           params.push(managerId); }
    if (search)                 { q += ' AND (u.full_name LIKE ? OR t.txn_ref LIKE ?)'; params.push(`%${search}%`, `%${search}%`); }
    q += ' GROUP BY t.id ORDER BY t.created_at DESC';

    const [sales] = await db.query(q, params);
    log('OWNER /sales - found:', sales.length);
    return res.json({ success: true, data: sales });
  } catch (err) {
    logErr('OWNER /sales', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] VENDORS  —  Screens 18, 19
// ENDPOINTS:
//   GET /api/owner/vendors      — list all vendors
//   GET /api/owner/vendors/:id  — vendor detail + stock + payouts + financials
// ============================================================

// ── GET /api/owner/vendors ────────────────────────────────────
ownerRouter.get('/vendors', async (req, res) => {
  log('OWNER /vendors - query:', req.query);
  try {
    const { search } = req.query;
    let q = `
      SELECT u.*,
         COALESCE(SUM(vs.quantity_kg),0)  AS totalBrought,
         COALESCE(SUM(vs.sold_kg),0)      AS totalSold,
         COALESCE(SUM(vs.remaining_kg),0) AS totalRemaining,
         COALESCE((SELECT SUM(vp.commission_amt) FROM vendor_payouts vp WHERE vp.vendor_id=u.id),0) AS totalCommission,
         COALESCE((SELECT SUM(vp.amount_paid)    FROM vendor_payouts vp WHERE vp.vendor_id=u.id),0) AS totalPayout
       FROM users u
       LEFT JOIN vendor_stock vs ON vs.vendor_id=u.id
       WHERE u.role IN ('vendor','customer_vendor')`;
    const params = [];
    if (search && search.length >= 2) {
      q += ` AND (u.full_name LIKE ? OR u.vendor_name LIKE ? OR u.unique_id LIKE ? OR u.phone LIKE ?)`;
      const s = `%${search}%`;
      params.push(s, s, s, s);
    }
    q += ' GROUP BY u.id ORDER BY u.created_at DESC';

    const [vendors] = await db.query(q, params);
    log('OWNER /vendors - found:', vendors.length);
    return res.json({ success: true, data: vendors });
  } catch (err) {
    logErr('OWNER /vendors', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/vendors/:id ────────────────────────────────
ownerRouter.get('/vendors/:id', async (req, res) => {
  log('OWNER /vendors/:id - vendorId:', req.params.id);
  try {
    const { id } = req.params;
    const [[vendor]] = await db.query('SELECT * FROM users WHERE id=?', [id]);
    if (!vendor)
      return res.status(404).json({ success: false, message: 'Vendor not found' });

    const [stockHistory]  = await db.query(
      `SELECT vs.*, u.full_name AS recordedByName
       FROM vendor_stock vs JOIN users u ON u.id=vs.recorded_by
       WHERE vs.vendor_id=? ORDER BY vs.intake_date DESC`, [id]
    );
    const [payoutHistory] = await db.query(
      `SELECT vp.*, u.full_name AS paidByName
       FROM vendor_payouts vp JOIN users u ON u.id=vp.paid_by
       WHERE vp.vendor_id=? ORDER BY vp.paid_at DESC`, [id]
    );
    const [[summary]] = await db.query(
      `SELECT
         COALESCE(SUM(quantity_kg),0)  AS totalBrought,
         COALESCE(SUM(sold_kg),0)      AS totalSold,
         COALESCE(SUM(remaining_kg),0) AS totalRemaining
       FROM vendor_stock WHERE vendor_id=?`, [id]
    );
    const [[financials]] = await db.query(
      `SELECT
         COALESCE(SUM(commission_amt),0) AS totalCommission,
         COALESCE(SUM(net_amount),0)     AS totalNetEarned,
         COALESCE(SUM(amount_paid),0)    AS totalPaidOut
       FROM vendor_payouts WHERE vendor_id=?`, [id]
    );
    log('OWNER /vendors/:id - vendor:', vendor.full_name);
    return res.json({
      success: true,
      data: { vendor, stockHistory, payoutHistory, summary, financials },
    });
  } catch (err) {
    logErr('OWNER /vendors/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] DAILY REPORT  —  Screen 20
// ENDPOINT: GET /api/owner/reports/daily?date=YYYY-MM-DD
// Returns: date, sales, paymentsReceived, vegetableBreakdown,
//          vendorSummary, managerActivity, overdueCustomers, totalOutstanding
// ============================================================
ownerRouter.get('/reports/daily', async (req, res) => {
  log('OWNER /reports/daily - query:', req.query);
  try {
    const date = req.query.date || new Date().toISOString().split('T')[0];
    log('OWNER /reports/daily - date:', date);

    const [[sales]] = await db.query(
      `SELECT
         COUNT(*) AS totalTxns,
         COALESCE(SUM(total_amount),0)                                              AS totalRevenue,
         COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END),0)     AS cashSales,
         COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END),0)     AS creditSales,
         COALESCE(SUM(CASE WHEN is_return=1   THEN total_amount ELSE 0 END),0)     AS returnsAmount,
         COUNT(CASE WHEN is_return=1 THEN 1 END)                                   AS returnsCount
       FROM transactions WHERE DATE(created_at)=?`, [date]
    );
    const [[paymentsRcd]] = await db.query(
      `SELECT COALESCE(SUM(amount),0) AS received FROM payments WHERE DATE(paid_at)=?`, [date]
    );
    const [vegBreakdown] = await db.query(
      `SELECT ti.vegetable_name,
         SUM(ti.quantity_kg)  AS totalKg,
         SUM(ti.line_total)   AS totalRevenue,
         MIN(ti.price_per_kg) AS minPrice,
         MAX(ti.price_per_kg) AS maxPrice
       FROM transaction_items ti
       JOIN transactions t ON t.id=ti.transaction_id
       WHERE DATE(t.created_at)=? AND t.is_return=0
       GROUP BY ti.vegetable_name ORDER BY totalKg DESC`, [date]
    );
    const [vendorSummary] = await db.query(
      `SELECT u.full_name AS vendorName, u.unique_id AS vendorId,
         SUM(ti.quantity_kg)    AS kgSold,
         SUM(ti.line_total)     AS grossSales,
         SUM(ti.commission_amt) AS commissionEarned
       FROM transaction_items ti
       JOIN transactions t ON t.id=ti.transaction_id
       JOIN users u ON u.id=ti.vendor_id
       WHERE DATE(t.created_at)=? AND ti.vendor_id IS NOT NULL AND t.is_return=0
       GROUP BY ti.vendor_id`, [date]
    );
    const [managerActivity] = await db.query(
      `SELECT u.full_name AS managerName, u.unique_id,
         COUNT(t.id) AS txnCount,
         COALESCE(SUM(t.total_amount),0) AS totalSales,
         COUNT(CASE WHEN t.is_return=1 THEN 1 END) AS returnsCount
       FROM users u
       LEFT JOIN transactions t ON t.recorded_by=u.id AND DATE(t.created_at)=?
       WHERE u.role='manager' GROUP BY u.id`, [date]
    );
    const [[overdueCustomers]] = await db.query(
      `SELECT COUNT(DISTINCT COALESCE(customer_id,off_app_customer_id)) AS cnt
       FROM transactions
       WHERE status IN ('unpaid','partial') AND due_date IS NOT NULL AND due_date < CURDATE()`
    );
    const [[totalOutstanding]] = await db.query(
      `SELECT COALESCE(SUM(balance_due),0) AS total
       FROM transactions WHERE status IN ('unpaid','partial') AND is_return=0`
    );

    log('OWNER /reports/daily - totalRevenue:', sales.totalRevenue, '| date:', date);
    return res.json({
      success: true,
      data: {
        date, sales,
        paymentsReceived:   paymentsRcd.received,
        vegetableBreakdown: vegBreakdown,
        vendorSummary, managerActivity,
        overdueCustomers:   overdueCustomers.cnt,
        totalOutstanding:   totalOutstanding.total,
      },
    });
  } catch (err) {
    logErr('OWNER /reports/daily', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] ACTIVITY LOG  —  Screen 21
// ENDPOINT: GET /api/owner/activity?managerId=&actionType=&from=&to=
// ============================================================
ownerRouter.get('/activity', async (req, res) => {
  log('OWNER /activity - query:', req.query);
  try {
    const { managerId, actionType, from, to } = req.query;
    let q = `
      SELECT al.*, u.full_name AS performedByName, u.unique_id AS performedByUniqueId
      FROM activity_log al
      JOIN users u ON u.id=al.performed_by
      WHERE 1=1`;
    const params = [];

    if (managerId)  { q += ' AND al.performed_by=?';        params.push(managerId); }
    if (actionType) { q += ' AND al.action_type=?';         params.push(actionType); }
    if (from)       { q += ' AND DATE(al.performed_at)>=?'; params.push(from); }
    if (to)         { q += ' AND DATE(al.performed_at)<=?'; params.push(to); }
    q += ' ORDER BY al.performed_at DESC LIMIT 200';

    const [logs] = await db.query(q, params);
    log('OWNER /activity - found:', logs.length);
    return res.json({ success: true, data: logs });
  } catch (err) {
    logErr('OWNER /activity', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] COMMISSION  —  Screen 22
// ENDPOINTS:
//   GET /api/owner/commission       — current rate + history
//   PUT /api/owner/commission       — update rate
// ============================================================

// ── GET /api/owner/commission ─────────────────────────────────
ownerRouter.get('/commission', async (req, res) => {
  log('OWNER /commission GET - userId:', req.user.id);
  try {
    const [[settings]] = await db.query('SELECT * FROM shop_settings LIMIT 1');
    const [history]    = await db.query(
      `SELECT ch.*, u.full_name AS changedByName
       FROM commission_history ch JOIN users u ON u.id=ch.changed_by
       ORDER BY ch.changed_at DESC`
    );
    return res.json({ success: true, data: { currentRate: settings.commission_rate, history } });
  } catch (err) {
    logErr('OWNER /commission GET', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/commission ─────────────────────────────────
ownerRouter.put('/commission', async (req, res) => {
  log('OWNER PUT /commission - body:', req.body);
  try {
    const { newRate } = req.body;
    if (newRate === undefined || newRate === null || isNaN(newRate))
      return res.status(400).json({ success: false, message: 'Invalid rate' });

    const [[settings]] = await db.query('SELECT commission_rate FROM shop_settings LIMIT 1');
    const oldRate      = settings.commission_rate;

    await db.query(
      'UPDATE shop_settings SET commission_rate=?,updated_by=?,updated_at=NOW() WHERE id=1',
      [newRate, req.user.id]
    );
    await db.query(
      `INSERT INTO commission_history (old_rate,new_rate,changed_by) VALUES (?,?,?)`,
      [oldRate, newRate, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'commission_changed',
      recordType: 'shop_settings', recordId: 1,
      oldValues: { rate: oldRate }, newValues: { rate: newRate },
      description: `Commission rate changed from ${oldRate}% to ${newRate}%`,
    });
    log('OWNER PUT /commission SUCCESS -', oldRate, '->', newRate);
    return res.json({ success: true, message: `Commission updated to ${newRate}%` });
  } catch (err) {
    logErr('OWNER PUT /commission', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] SETTINGS  —  Screen 23
// CRITICAL: /settings/password MUST be before /settings (Express route order)
// ENDPOINTS:
//   PUT /api/owner/settings/password  — change owner password
//   GET /api/owner/settings           — get shop settings + owner profile
//   PUT /api/owner/settings           — update shop settings
// ============================================================

// ── PUT /api/owner/settings/password  ← BEFORE /settings GET/PUT
ownerRouter.put('/settings/password', async (req, res) => {
  log('OWNER PUT /settings/password - userId:', req.user.id);
  try {
    const { currentPassword, newPassword } = req.body;
    if (!currentPassword || !newPassword)
      return res.status(400).json({ success: false, message: 'Both passwords required' });
    if (newPassword.length < 6)
      return res.status(400).json({ success: false, message: 'New password must be at least 6 characters' });

    const [[user]] = await db.query(
      `SELECT password, phone FROM users WHERE id = ?`, [req.user.id]
    );
    if (!await bcrypt.compare(currentPassword, user.password))
      return res.status(401).json({ success: false, message: 'Current password is incorrect' });

    await db.query(
      `UPDATE users SET password=?, updated_at=NOW() WHERE id=?`,
      [await bcrypt.hash(newPassword, 10), req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'settings_updated',
      recordType: 'users', recordId: req.user.id,
      description: 'Owner changed their password',
    });
    log('OWNER PUT /settings/password SUCCESS');
    return res.json({ success: true, message: 'Password changed successfully' });
  } catch (err) {
    logErr('OWNER PUT /settings/password', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/settings ───────────────────────────────────
ownerRouter.get('/settings', async (req, res) => {
  log('OWNER GET /settings - userId:', req.user.id);
  try {
    const [[settings]] = await db.query('SELECT * FROM shop_settings WHERE id = 1');
    const [[owner]]    = await db.query(
      `SELECT full_name, phone, unique_id, lang_pref FROM users WHERE id = ?`,
      [req.user.id]
    );
    return res.json({ success: true, data: { settings: settings || {}, owner: owner || {} } });
  } catch (err) {
    logErr('OWNER GET /settings', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/settings ───────────────────────────────────
ownerRouter.put('/settings', async (req, res) => {
  log('OWNER PUT /settings - body:', req.body);
  try {
    const { shopName, address, phone, langPref } = req.body;
    await db.query(
      `UPDATE shop_settings SET shop_name=?,address=?,phone=?,updated_by=?,updated_at=NOW() WHERE id=1`,
      [shopName, address, phone, req.user.id]
    );
    if (langPref)
      await db.query('UPDATE users SET lang_pref=?,updated_at=NOW() WHERE id=?', [langPref, req.user.id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'settings_updated',
      recordType: 'shop_settings', recordId: 1,
      description: 'Shop settings updated by owner',
    });
    log('OWNER PUT /settings SUCCESS');
    return res.json({ success: true, message: 'Settings updated' });
  } catch (err) {
    logErr('OWNER PUT /settings', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] NOTIFICATIONS  —  Screen 24
// CRITICAL: /notifications/read-all MUST be before /:id/read
// ENDPOINTS:
//   GET /api/owner/notifications             — list notifications
//   PUT /api/owner/notifications/read-all    — mark all read
//   PUT /api/owner/notifications/:id/read    — mark one read
// ============================================================

// ── GET /api/owner/notifications ─────────────────────────────
ownerRouter.get('/notifications', async (req, res) => {
  log('OWNER /notifications - userId:', req.user.id);
  try {
    const [notifs]   = await db.query(
      `SELECT * FROM notifications WHERE recipient_id=? ORDER BY created_at DESC LIMIT 100`,
      [req.user.id]
    );
    const [[unread]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM notifications WHERE recipient_id=? AND is_read=0`,
      [req.user.id]
    );
    return res.json({ success: true, data: notifs, unreadCount: unread.cnt });
  } catch (err) {
    logErr('OWNER /notifications', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/notifications/read-all  ← MUST be before /:id/read
ownerRouter.put('/notifications/read-all', async (req, res) => {
  log('OWNER /notifications/read-all - userId:', req.user.id);
  try {
    await db.query(
      'UPDATE notifications SET is_read=1 WHERE recipient_id=?', [req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    logErr('OWNER /notifications/read-all', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/notifications/:id/read ────────────────────
ownerRouter.put('/notifications/:id/read', async (req, res) => {
  log('OWNER /notifications/:id/read - notifId:', req.params.id, 'userId:', req.user.id);
  try {
    await db.query(
      'UPDATE notifications SET is_read=1 WHERE id=? AND recipient_id=?',
      [req.params.id, req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    logErr('OWNER /notifications/:id/read', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] SALARY
// ENDPOINTS:
//   GET  /api/owner/salary/pay          ← must be before /:userId
//   POST /api/owner/salary              — set/update monthly salary
//   POST /api/owner/salary/pay          — record salary payment
//   GET  /api/owner/salary/:userId      — salary history for a user
// ============================================================

// ── POST /api/owner/salary ────────────────────────────────────
ownerRouter.post('/salary', async (req, res) => {
  log('OWNER POST /salary - body:', req.body);
  try {
    const { userId, amount } = req.body;
    if (!userId || !amount)
      return res.status(400).json({ success: false, message: 'userId and amount required' });
    await db.query(
      `INSERT INTO salaries (user_id,monthly_amount,effective_from,set_by) VALUES (?,?,CURDATE(),?)`,
      [userId, amount, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'salary_set',
      recordType: 'users', recordId: userId,
      description: `Salary set to Rs ${amount} for user #${userId}`,
    });
    log('OWNER POST /salary SUCCESS - userId:', userId, 'amount:', amount);
    return res.json({ success: true, message: 'Salary updated' });
  } catch (err) {
    logErr('OWNER POST /salary', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/salary/pay  ← MUST be before /:userId ────
ownerRouter.post('/salary/pay', async (req, res) => {
  log('OWNER POST /salary/pay - body:', req.body);
  try {
    const { userId, amount, type, notes } = req.body;
    if (!userId || !amount)
      return res.status(400).json({ success: false, message: 'userId and amount required' });
    await db.query(
      `INSERT INTO salary_payments (user_id,amount,type,notes,paid_by) VALUES (?,?,?,?,?)`,
      [userId, amount, type || 'salary', notes || null, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'salary_paid',
      recordType: 'users', recordId: userId,
      description: `${type || 'Salary'} Rs ${amount} paid to user #${userId}`,
    });
    await sendNotification({
      recipientId: userId,
      type: 'salary_credited',
      title: 'Salary Credited', titleUrdu: 'تنخواہ جمع',
      body: `Rs ${amount} has been credited to your account`,
      bodyUrdu: `Rs ${amount} آپ کے اکاؤنٹ میں جمع ہو گئی`,
    });
    log('OWNER POST /salary/pay SUCCESS - userId:', userId, 'amount:', amount, 'type:', type);
    return res.json({ success: true, message: 'Payment recorded' });
  } catch (err) {
    logErr('OWNER POST /salary/pay', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/salary/:userId ────────────────────────────
ownerRouter.get('/salary/:userId', async (req, res) => {
  log('OWNER /salary/:userId - userId:', req.params.userId);
  try {
    const { userId } = req.params;
    const [[current]] = await db.query(
      `SELECT * FROM salaries WHERE user_id=? ORDER BY id DESC LIMIT 1`, [userId]
    );
    const [history] = await db.query(
      `SELECT sp.*, u.full_name AS paidByName
       FROM salary_payments sp JOIN users u ON u.id=sp.paid_by
       WHERE sp.user_id=? ORDER BY sp.paid_at DESC`, [userId]
    );
    return res.json({ success: true, data: { currentSalary: current, history } });
  } catch (err) {
    logErr('OWNER /salary/:userId', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [OWNER] VEGETABLES / PRICE MANAGEMENT
// ENDPOINTS:
//   GET  /api/owner/vegetables          — list active vegetables
//   POST /api/owner/vegetables          — add vegetable
//   PUT  /api/owner/vegetables/:id      — update name/price
//   GET  /api/owner/vegetables/:id/history  — price change history
// ============================================================

// ── GET /api/owner/vegetables ─────────────────────────────────
ownerRouter.get('/vegetables', async (req, res) => {
  log('OWNER /vegetables - userId:', req.user.id);
  try {
    const [veg] = await db.query('SELECT * FROM vegetables WHERE is_active=1 ORDER BY name');
    return res.json({ success: true, data: veg });
  } catch (err) {
    logErr('OWNER /vegetables', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── POST /api/owner/vegetables ────────────────────────────────
ownerRouter.post('/vegetables', async (req, res) => {
  log('OWNER POST /vegetables - body:', req.body);
  try {
    const { name, nameUrdu, price } = req.body;
    if (!name || !price)
      return res.status(400).json({ success: false, message: 'name and price required' });
    const [result] = await db.query(
      `INSERT INTO vegetables (name,name_urdu,current_price,created_by) VALUES (?,?,?,?)`,
      [name, nameUrdu || null, price, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'price_changed',
      recordType: 'vegetables', recordId: result.insertId,
      description: `Vegetable "${name}" added at Rs ${price}/kg`,
    });
    log('OWNER POST /vegetables SUCCESS - id:', result.insertId, 'name:', name);
    return res.status(201).json({ success: true, message: 'Vegetable added', id: result.insertId });
  } catch (err) {
    logErr('OWNER POST /vegetables', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── PUT /api/owner/vegetables/:id ────────────────────────────
ownerRouter.put('/vegetables/:id', async (req, res) => {
  log('OWNER PUT /vegetables/:id - vegId:', req.params.id, '| body:', req.body);
  try {
    const { id } = req.params;
    const { name, nameUrdu, price } = req.body;
    const [[old]] = await db.query('SELECT * FROM vegetables WHERE id=?', [id]);
    if (!old)
      return res.status(404).json({ success: false, message: 'Not found' });

    if (price && parseFloat(price) !== parseFloat(old.current_price))
      await db.query(
        `INSERT INTO vegetable_price_history (vegetable_id,old_price,new_price,changed_by)
         VALUES (?,?,?,?)`,
        [id, old.current_price, price, req.user.id]
      );

    await db.query(
      'UPDATE vegetables SET name=?,name_urdu=?,current_price=?,updated_at=NOW() WHERE id=?',
      [name || old.name, nameUrdu ?? old.name_urdu, price || old.current_price, id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'price_changed',
      recordType: 'vegetables', recordId: id,
      oldValues: { price: old.current_price }, newValues: { price },
      description: `${old.name} price changed from Rs ${old.current_price} to Rs ${price}`,
    });
    log('OWNER PUT /vegetables/:id SUCCESS - name:', old.name, '| old price:', old.current_price, '-> new:', price);
    return res.json({ success: true, message: 'Updated' });
  } catch (err) {
    logErr('OWNER PUT /vegetables/:id', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ── GET /api/owner/vegetables/:id/history ────────────────────
ownerRouter.get('/vegetables/:id/history', async (req, res) => {
  log('OWNER /vegetables/:id/history - vegId:', req.params.id);
  try {
    const [history] = await db.query(
      `SELECT vph.*, u.full_name AS changedByName, v.name AS vegetableName
       FROM vegetable_price_history vph
       JOIN users u ON u.id=vph.changed_by
       JOIN vegetables v ON v.id=vph.vegetable_id
       WHERE vph.vegetable_id=? ORDER BY vph.changed_at DESC`,
      [req.params.id]
    );
    return res.json({ success: true, data: history });
  } catch (err) {
    logErr('OWNER /vegetables/:id/history', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SABZIDUKAN — server.js  ARTIFACT 4 of 4
// Manager Routes (Screens 25–46) + Mount Routers + Server Start
// Paste DIRECTLY after Artifact 3
// ============================================================

// ============================================================
// MANAGER ROUTES  —  direct app.* routes
// All protected by: verifyToken, isManager
// ============================================================

// ============================================================
// [MANAGER] DASHBOARD  —  Screen 25
// ENDPOINT: GET /api/manager/dashboard
// ============================================================
app.get('/api/manager/dashboard', verifyToken, isManager, async (req, res) => {
  const managerId = req.user.id;
  const today = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Karachi' });
  log('MANAGER /dashboard - managerId:', managerId, '| today:', today);
  try {
    const [[txnStats]] = await db.query(`
      SELECT
        COUNT(*) AS totalTxns,
        COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END), 0) AS cashCollected,
        COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END), 0) AS creditGiven
      FROM transactions
      WHERE recorded_by = ?
        AND DATE(created_at) = ?
        AND is_return = 0
    `, [managerId, today]);

    const [[pymtStats]] = await db.query(`
      SELECT COALESCE(SUM(amount), 0) AS paymentsReceived
      FROM payments
      WHERE received_by = ?
        AND DATE(paid_at) = ?
    `, [managerId, today]);

    const [[vpStats]] = await db.query(`
      SELECT COALESCE(SUM(amount_paid), 0) AS vendorPayouts
      FROM vendor_payouts
      WHERE paid_by = ?
        AND DATE(paid_at) = ?
    `, [managerId, today]);

    const [[overdueRows]] = await db.query(`
      SELECT COUNT(DISTINCT customer_id) AS overdueCustomers
      FROM transactions
      WHERE type='credit'
        AND status != 'paid'
        AND due_date IS NOT NULL
        AND due_date < CURDATE()
    `);

    log('MANAGER /dashboard - totalTxns:', txnStats.totalTxns,
        '| cash:', txnStats.cashCollected,
        '| credit:', txnStats.creditGiven,
        '| payments:', pymtStats.paymentsReceived);

    res.json({
      success: true,
      data: {
        totalTxns:        txnStats.totalTxns,
        cashCollected:    parseFloat(txnStats.cashCollected    || 0),
        creditGiven:      parseFloat(txnStats.creditGiven      || 0),
        paymentsReceived: parseFloat(pymtStats.paymentsReceived|| 0),
        vendorPayouts:    parseFloat(vpStats.vendorPayouts     || 0),
        overdueCustomers: overdueRows.overdueCustomers,
      }
    });
  } catch (err) {
    logErr('MANAGER /dashboard', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] VEGETABLES  —  Screen 26
// ENDPOINT: GET /api/manager/vegetables
// ============================================================
app.get('/api/manager/vegetables', verifyToken, isManager, async (req, res) => {
  log('MANAGER /vegetables - managerId:', req.user.id);
  try {
    const [rows] = await db.query(
      `SELECT id, name, name_urdu, current_price, unit FROM vegetables WHERE is_active = 1 ORDER BY name`
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /vegetables', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] PROFILE  —  Screen (Profile)
// ============================================================
app.get('/api/manager/profile', verifyToken, isManager, async (req, res) => {
  try {
    const [[profile]] = await db.query(
      `SELECT id, unique_id, full_name, phone, nickname, created_at FROM users WHERE id = ?`,
      [req.user.id]
    );
    res.json({ success: true, data: profile });
  } catch (err) {
    logErr('MANAGER /profile', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/change-password', verifyToken, isManager, async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  if (!currentPassword || !newPassword)
    return res.status(400).json({ success: false, message: 'Both passwords required' });
  try {
    const [[user]] = await db.query(`SELECT password FROM users WHERE id = ?`, [req.user.id]);
    const match = await bcrypt.compare(currentPassword, user.password);
    if (!match)
      return res.status(401).json({ success: false, message: 'Current password incorrect' });
    const hashed = await bcrypt.hash(newPassword, 10);
    await db.query(`UPDATE users SET password = ? WHERE id = ?`, [hashed, req.user.id]);
    res.json({ success: true, message: 'Password changed' });
  } catch (err) {
    logErr('MANAGER /change-password', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] SUBMIT TRANSACTION  —  Screen 26
// ENDPOINT: POST /api/manager/transactions
// Body: { customerId?, items:[{vegetableId, qty, pricePerKg}], type, dueDate? }
// ============================================================
app.post('/api/manager/transactions', verifyToken, isManager, async (req, res) => {
  const { customerId, items, type, dueDate } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /transactions - managerId:', managerId, '| type:', type, '| items:', items?.length);

  if (!items || !items.length || !type)
    return res.status(400).json({ success: false, message: 'Items and payment type required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [[settings]] = await conn.query(`SELECT commission_rate FROM shop_settings WHERE id = 1`);
    const commissionRate = parseFloat(settings?.commission_rate || 0);

    let totalAmount = 0;
    const enrichedItems = [];

    for (const item of items) {
  const itemName   = item.itemName || item.vegetableName || 'Item';
  const pricePerKg = parseFloat(item.pricePerKg) || 0;
  const qty        = parseFloat(item.qty);
  const lineTotal  = parseFloat((qty * pricePerKg).toFixed(2));
  totalAmount     += lineTotal;

  // vendor is passed directly from Flutter (_CartItem has vendor map)
  const vendorId   = item.vendorId   || null;
  const vendorName = item.vendorName || null;
  let commissionAmt = 0, vendorNet = 0;

  if (vendorId) {
    commissionAmt = parseFloat((lineTotal * commissionRate / 100).toFixed(2));
    vendorNet     = parseFloat((lineTotal - commissionAmt).toFixed(2));
  }

  enrichedItems.push({
    vegetableId: null, vegetableName: itemName,
    qty, pricePerKg, lineTotal,
    vendorId, vendorName, commissionRate, commissionAmt, vendorNet,
  });
}

    const txnRef  = await generateTxnRef();
    const status  = type === 'cash' ? 'paid' : 'unpaid';
    const amtPaid = type === 'cash' ? totalAmount : 0;
    const balDue  = type === 'cash' ? 0 : totalAmount;

    const [txnResult] = await conn.query(`
      INSERT INTO transactions
        (txn_ref, customer_id, type, total_amount, amount_paid, balance_due, status, due_date, recorded_by)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [txnRef, customerId || null, type, totalAmount, amtPaid, balDue, status, dueDate || null, managerId]);

    const txnId = txnResult.insertId;

    for (const item of enrichedItems) {
      await conn.query(`
        INSERT INTO transaction_items
          (transaction_id, vegetable_id, vegetable_name, quantity_kg, price_per_kg, line_total,
           vendor_id, vendor_name, commission_rate, commission_amt, vendor_net)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [txnId, item.vegetableId, item.vegetableName, item.qty, item.pricePerKg, item.lineTotal,
          item.vendorId, item.vendorName, item.commissionRate, item.commissionAmt, item.vendorNet]);
    }

    if (customerId && type === 'credit' && dueDate) {
      await conn.query(`
        INSERT INTO notifications
          (recipient_id, type, title, title_urdu, body, body_urdu, related_record_type, related_record_id)
        VALUES
          (?, 'due_date_reminder', 'Due Date Set', 'آخری تاریخ مقرر', ?, ?, 'transaction', ?),
          (?, 'due_date_reminder', 'Due Date Set', 'آخری تاریخ مقرر', ?, ?, 'transaction', ?)
      `, [
        customerId,
        `Your purchase of Rs.${totalAmount} is due on ${dueDate}`,
        `آپ کی خریداری ${dueDate} تک ادا کریں`,
        txnId,
        managerId,
        `Customer payment of Rs.${totalAmount} due on ${dueDate}`,
        `گاہک کی ${dueDate} تک رقم`,
        txnId,
      ]);
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, new_values, description)
      VALUES (?, 'sale_recorded', 'transaction', ?, ?, ?)
    `, [managerId, txnId, JSON.stringify({ txnRef, type, totalAmount }),
        `Sale ${txnRef} of Rs ${totalAmount} recorded`]);

    await conn.commit();
    log('MANAGER POST /transactions SUCCESS - txnId:', txnId, '| txnRef:', txnRef, '| total:', totalAmount);
    res.json({ success: true, data: { id: txnId, txnRef, totalAmount } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /transactions', err);
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// [MANAGER] TRANSACTION RECEIPT
// ENDPOINT: GET /api/manager/transactions/:id/receipt
// ============================================================
app.get('/api/manager/transactions/:id/receipt', verifyToken, isManager, async (req, res) => {
  log('MANAGER /transactions/:id/receipt - txnId:', req.params.id);
  try {
    const [[txn]] = await db.query(`
      SELECT t.*, u.full_name AS customer_name, u.unique_id AS customer_uid
      FROM transactions t LEFT JOIN users u ON u.id = t.customer_id
      WHERE t.id = ?
    `, [req.params.id]);
    if (!txn) return res.status(404).json({ success: false, message: 'Not found' });
    const [items] = await db.query(`SELECT * FROM transaction_items WHERE transaction_id = ?`, [req.params.id]);
    res.json({ success: true, data: { ...txn, items } });
  } catch (err) {
    logErr('MANAGER /transactions/:id/receipt', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] PARKED TRANSACTIONS  —  Screen 26 (Park/Resume)
// ENDPOINTS:
//   GET    /api/manager/parked       — list my parked carts
//   POST   /api/manager/parked       — save parked cart
//   DELETE /api/manager/parked/:id   — discard parked cart
// ============================================================
app.get('/api/manager/parked', verifyToken, isManager, async (req, res) => {
  log('MANAGER /parked - managerId:', req.user.id);
  try {
    const [rows] = await db.query(
      `SELECT * FROM parked_transactions WHERE manager_id = ? ORDER BY parked_at DESC`,
      [req.user.id]
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /parked GET', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/parked', verifyToken, isManager, async (req, res) => {
  const { cart_data, customer_id, customer_name, payment_type, due_date } = req.body;
  log('MANAGER POST /parked - managerId:', req.user.id);
  try {
    const [result] = await db.query(`
      INSERT INTO parked_transactions (manager_id, customer_id, customer_name, cart_data, payment_type, due_date)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [req.user.id, customer_id || null, customer_name || null,
        JSON.stringify(cart_data), payment_type || 'cash', due_date || null]);
    res.json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    logErr('MANAGER POST /parked', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.delete('/api/manager/parked/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER DELETE /parked/:id - id:', req.params.id);
  try {
    await db.query(`DELETE FROM parked_transactions WHERE id = ? AND manager_id = ?`,
      [req.params.id, req.user.id]);
    res.json({ success: true });
  } catch (err) {
    logErr('MANAGER DELETE /parked/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] CUSTOMER SEARCH  —  Screen 27
// ⚠️  MUST be before /api/manager/customers/:id
// ENDPOINT: GET /api/manager/customers/search?q=
// ============================================================
app.get('/api/manager/customers/search', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
  log('MANAGER /customers/search - q:', q);
  try {
    const like = `%${q}%`;
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance,
             MAX(t.created_at) AS lastTxnDate
      FROM users u
      LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE u.role IN ('customer','customer_vendor')
        AND (u.full_name LIKE ? OR u.phone LIKE ? OR u.nickname LIKE ? OR u.unique_id LIKE ?)
      GROUP BY u.id ORDER BY u.full_name LIMIT 20
    `, [like, like, like, like]);
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /customers/search', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] CUSTOMER LIST  —  Screen 30
// ENDPOINT: GET /api/manager/customers?search=&filter=
// ============================================================
app.get('/api/manager/customers', verifyToken, isManager, async (req, res) => {
  const search = (req.query.search && req.query.search !== 'undefined' && req.query.search !== 'null')
    ? req.query.search.trim() : null;
  const filter = (req.query.filter && req.query.filter !== 'undefined' && req.query.filter !== 'null')
    ? req.query.filter.trim() : null;
 
  log('MANAGER /customers - search:', search, '| filter:', filter);
  try {
    let where = `u.role IN ('customer','customer_vendor')`;
    const params = [];
 
    if (search && search.length > 0) {
      where += ` AND (u.full_name LIKE ? OR u.phone LIKE ? OR u.nickname LIKE ? OR u.unique_id LIKE ?)`;
      const like = `%${search}%`;
      params.push(like, like, like, like);
    }
    if (filter === 'Inactive') where += ` AND u.is_active = 0`;
 
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance,
             MAX(t.created_at) AS lastTxnDate,
             CASE
               WHEN EXISTS (
                 SELECT 1 FROM transactions t2
                 WHERE t2.customer_id = u.id
                   AND t2.type = 'credit'
                   AND t2.status != 'paid'
                   AND t2.due_date IS NOT NULL
                   AND t2.due_date < CURDATE()
               ) THEN 1 ELSE 0
             END AS isOverdue
      FROM users u
      LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE ${where}
      GROUP BY u.id
      ORDER BY outstandingBalance DESC, u.full_name
    `, params);
 
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /customers', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] WALK-IN SALES LIST
// ENDPOINT: GET /api/manager/walkin-sales
// ============================================================
app.get('/api/manager/walkin-sales', verifyToken, isManager, async (req, res) => {
  const search = req.query.search || null;
  log('MANAGER /walkin-sales - managerId:', req.user.id);
  try {
    let where = `t.customer_id IS NULL AND t.off_app_customer_id IS NULL AND t.is_return = 0`;
    const params = [];
    if (search) {
      where += ` AND t.txn_ref LIKE ?`;
      params.push(`%${search}%`);
    }
    const [rows] = await db.query(`
      SELECT
        t.id, t.txn_ref, t.total_amount, t.type, t.status, t.created_at,
        GROUP_CONCAT(ti.vegetable_name, ' (', ti.quantity_kg, 'kg)' SEPARATOR ', ') AS itemsSummary
      FROM transactions t
      LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
      WHERE ${where}
      GROUP BY t.id
      ORDER BY t.created_at DESC
      LIMIT 100
    `, params);
    console.log('[DEBUG] walkin-sales rows:', JSON.stringify(rows.slice(0, 2)));
res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /walkin-sales', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] CUSTOMER DETAIL  —  Screen 31
// ENDPOINT: GET /api/manager/customers/:id
// ============================================================
app.get('/api/manager/customers/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER /customers/:id - customerId:', req.params.id);
  try {
    const [[customer]] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active, u.created_at,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance
      FROM users u LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE u.id = ? GROUP BY u.id
    `, [req.params.id]);
    if (!customer) return res.status(404).json({ success: false, message: 'Customer not found' });

    const [purchases] = await db.query(`
      SELECT t.*,
             GROUP_CONCAT(ti.vegetable_name, ' (', ti.quantity_kg, 'kg)' SEPARATOR ', ') AS itemsSummary
      FROM transactions t
      LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
      WHERE t.customer_id = ? AND t.is_return = 0
      GROUP BY t.id ORDER BY t.created_at DESC
    `, [req.params.id]);

    const [payments] = await db.query(`
      SELECT p.*, u.full_name AS receivedByName
      FROM payments p JOIN users u ON u.id = p.received_by
      WHERE p.customer_id = ? ORDER BY p.paid_at DESC
    `, [req.params.id]);

    res.json({ success: true, data: { customer, purchases, payments } });
  } catch (err) {
    logErr('MANAGER /customers/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] RECORD PAYMENT  —  Screen 32
// ENDPOINT: POST /api/manager/customers/:id/payment
// ============================================================
app.post('/api/manager/customers/:id/payment', verifyToken, isManager, async (req, res) => {
  const { amount, notes } = req.body;
  const customerId = parseInt(req.params.id);
  const managerId  = req.user.id;
  log('MANAGER POST /customers/:id/payment - customerId:', customerId, '| amount:', amount);

  if (!amount || amount <= 0)
    return res.status(400).json({ success: false, message: 'Valid amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [[balRow]] = await conn.query(`
      SELECT COALESCE(SUM(balance_due), 0) AS outstanding
      FROM transactions WHERE customer_id = ? AND status != 'paid' AND is_return = 0
    `, [customerId]);

    const balanceBefore = parseFloat(balRow.outstanding);
    const balanceAfter  = Math.max(0, parseFloat((balanceBefore - amount).toFixed(2)));

    await conn.query(`
      INSERT INTO payments (customer_id, amount, balance_before, balance_after, received_by, notes)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [customerId, amount, balanceBefore, balanceAfter, managerId, notes || null]);

    let remaining = parseFloat(amount);
    const [unpaidTxns] = await conn.query(`
      SELECT id, balance_due FROM transactions
      WHERE customer_id = ? AND status != 'paid' AND is_return = 0
      ORDER BY created_at ASC
    `, [customerId]);

    for (const txn of unpaidTxns) {
      if (remaining <= 0) break;
      const txnBal = parseFloat(txn.balance_due);
      if (remaining >= txnBal) {
        await conn.query(`UPDATE transactions SET balance_due=0, amount_paid=total_amount, status='paid' WHERE id=?`, [txn.id]);
        remaining -= txnBal;
      } else {
        await conn.query(`
          UPDATE transactions SET balance_due=balance_due-?, amount_paid=amount_paid+?, status='partial' WHERE id=?
        `, [remaining, remaining, txn.id]);
        remaining = 0;
      }
    }

    await conn.query(`
      INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu)
      VALUES (?, 'payment_received', 'Payment Received', 'ادائیگی موصول', ?, ?)
    `, [customerId,
        `Rs.${amount} received. Remaining: Rs.${balanceAfter}`,
        `${amount} روپے موصول ہوئے۔ باقی: ${balanceAfter} روپے`]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'payment_received', 'payment', ?, ?)
    `, [managerId, customerId, `Payment Rs.${amount} received from customer #${customerId}`]);

    await conn.commit();
    log('MANAGER POST /customers/:id/payment SUCCESS - before:', balanceBefore, '-> after:', balanceAfter);
    res.json({ success: true, data: { balanceBefore, balanceAfter, amountPaid: amount } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /customers/:id/payment', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// [MANAGER] CUSTOMER DUES RECEIPT  —  Screen 33
// ENDPOINT: GET /api/manager/customers/:id/receipt
// ============================================================
app.get('/api/manager/customers/:id/receipt', verifyToken, isManager, async (req, res) => {
  log('MANAGER /customers/:id/receipt - customerId:', req.params.id);
  try {
    const [[customer]] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone,
             COALESCE(SUM(CASE WHEN t.status!='paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance
      FROM users u LEFT JOIN transactions t ON t.customer_id=u.id
      WHERE u.id=? GROUP BY u.id
    `, [req.params.id]);

    const [unpaidTxns] = await db.query(`
      SELECT t.id, t.txn_ref, t.total_amount, t.balance_due, t.created_at, t.due_date,
             GROUP_CONCAT(ti.vegetable_name,' (',ti.quantity_kg,'kg)' SEPARATOR ', ') AS items
      FROM transactions t
      LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
      WHERE t.customer_id=? AND t.status!='paid' AND t.is_return=0
      GROUP BY t.id ORDER BY t.created_at ASC
    `, [req.params.id]);

    res.json({ success: true, data: { customer, unpaid_transactions: unpaidTxns } });
  } catch (err) {
    logErr('MANAGER /customers/:id/receipt', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] ADD REGISTERED CUSTOMER  —  Screen 34
// ENDPOINT: POST /api/manager/customers
// ============================================================
app.post('/api/manager/customers', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, nickname } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /customers - fullName:', fullName, '| phone:', phone);

  if (!fullName || !phone)
    return res.status(400).json({ success: false, message: 'Name and phone required' });

  try {
    const [[existing]] = await db.query(`SELECT id FROM users WHERE phone=?`, [phone]);
    if (existing)
      return res.status(409).json({ success: false, message: 'Phone already registered' });

    const uniqueId   = await generateUniqueId('customer');
    const hashedPass = await bcrypt.hash(phone.slice(-4), 10);

    const [result] = await db.query(`
      INSERT INTO users (unique_id, full_name, phone, nickname, password, role, added_by)
      VALUES (?, ?, ?, ?, ?, 'customer', ?)
    `, [uniqueId, fullName, phone, nickname || null, hashedPass, managerId]);

    await db.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'customer_added', 'user', ?, ?)
    `, [managerId, result.insertId, `Customer ${fullName} added by manager`]);

    log('MANAGER POST /customers SUCCESS - id:', result.insertId, '| uniqueId:', uniqueId);
    res.json({ success: true, data: { id: result.insertId, uniqueId } });
  } catch (err) {
    logErr('MANAGER POST /customers', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] OFF-APP CUSTOMERS  —  Screens 35, 36, 37
// ENDPOINTS:
//   POST /api/manager/off-app-customers                — add
//   GET  /api/manager/off-app-customers/:id            — detail
//   POST /api/manager/off-app-customers/:id/payment    — payment
//   PUT  /api/manager/off-app-customers/:id/settle     — settle
//   POST /api/manager/off-app-customers/:id/link       — link to registered user
// ============================================================
app.post('/api/manager/off-app-customers', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, nickname, areaReference, items, totalAmount, dueDate, notes } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /off-app-customers - fullName:', fullName);
  if (!fullName) return res.status(400).json({ success: false, message: 'Name required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [result] = await conn.query(`
      INSERT INTO off_app_customers
        (full_name, phone, nickname, area_reference, total_credit, balance_due, due_date, notes, recorded_by)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [fullName, phone||null, nickname||null, areaReference||null,
        totalAmount||0, totalAmount||0, dueDate||null, notes||null, managerId]);

    const offAppId = result.insertId;

    if (items && items.length > 0) {
      const txnRef = await generateTxnRef();
      const [txnRes] = await conn.query(`
        INSERT INTO transactions
          (txn_ref, off_app_customer_id, type, total_amount, balance_due, status, due_date, recorded_by)
        VALUES (?, ?, 'credit', ?, ?, 'unpaid', ?, ?)
      `, [txnRef, offAppId, totalAmount||0, totalAmount||0, dueDate||null, managerId]);

      const txnId = txnRes.insertId;
      for (const item of items) {
        if (!item.vegetableId) continue;
        const [[veg]] = await conn.query(`SELECT name, current_price FROM vegetables WHERE id=?`, [item.vegetableId]);
        const qty   = parseFloat(item.qty) || 0;
        const price = parseFloat(item.pricePerKg) || parseFloat(veg?.current_price || 0);
        await conn.query(`
          INSERT INTO transaction_items (transaction_id, vegetable_id, vegetable_name, quantity_kg, price_per_kg, line_total)
          VALUES (?, ?, ?, ?, ?, ?)
        `, [txnId, item.vegetableId, veg?.name||'', qty, price, qty*price]);
      }
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'off_app_customer_added', 'off_app_customer', ?, ?)
    `, [managerId, offAppId, `Off-app customer ${fullName} added`]);

    await conn.commit();
    log('MANAGER POST /off-app-customers SUCCESS - offAppId:', offAppId);
    res.json({ success: true, data: { id: offAppId } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /off-app-customers', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

app.get('/api/manager/off-app-customers/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER /off-app-customers/:id - id:', req.params.id);
  try {
    const [[customer]] = await db.query(`SELECT * FROM off_app_customers WHERE id=?`, [req.params.id]);
    if (!customer) return res.status(404).json({ success: false, message: 'Not found' });

    const [purchases] = await db.query(`
      SELECT t.id, t.txn_ref, t.total_amount, t.created_at,
             GROUP_CONCAT(ti.vegetable_name,' (',ti.quantity_kg,'kg)' SEPARATOR ', ') AS items_summary
      FROM transactions t
      LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
      WHERE t.off_app_customer_id=? AND t.is_return=0
      GROUP BY t.id ORDER BY t.created_at DESC
    `, [req.params.id]);

    const [payments] = await db.query(`
      SELECT p.*, u.full_name AS receivedByName
      FROM payments p JOIN users u ON u.id=p.received_by
      WHERE p.off_app_customer_id=? ORDER BY p.paid_at DESC
    `, [req.params.id]);

    res.json({ success: true, data: { ...customer, purchases, payments } });
  } catch (err) {
    logErr('MANAGER /off-app-customers/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/off-app-customers/:id/payment', verifyToken, isManager, async (req, res) => {
  const { amount } = req.body;
  const offAppId  = parseInt(req.params.id);
  const managerId = req.user.id;
  log('MANAGER POST /off-app-customers/:id/payment - offAppId:', offAppId, '| amount:', amount);
  if (!amount || amount <= 0) return res.status(400).json({ success: false, message: 'Valid amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [[cust]] = await conn.query(`SELECT balance_due FROM off_app_customers WHERE id=?`, [offAppId]);
    const balBefore = parseFloat(cust.balance_due);
    const balAfter  = Math.max(0, parseFloat((balBefore - amount).toFixed(2)));

    await conn.query(`
      INSERT INTO payments (off_app_customer_id, amount, balance_before, balance_after, received_by)
      VALUES (?, ?, ?, ?, ?)
    `, [offAppId, amount, balBefore, balAfter, managerId]);

    await conn.query(`
      UPDATE off_app_customers
      SET total_paid=total_paid+?, balance_due=?, status=?, last_updated_by=?, updated_at=NOW()
      WHERE id=?
    `, [amount, balAfter, balAfter <= 0 ? 'settled' : 'active', managerId, offAppId]);

    await conn.commit();
    log('MANAGER POST /off-app-customers/:id/payment SUCCESS - before:', balBefore, '-> after:', balAfter);
    res.json({ success: true, data: { balanceBefore: balBefore, balanceAfter: balAfter } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /off-app-customers/:id/payment', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

app.get('/api/manager/offapp', verifyToken, isManager, async (req, res) => {
  const search = req.query.search || null;
  try {
    let where = `status != 'linked'`;
    const params = [];
    if (search) {
      where += ` AND (full_name LIKE ? OR phone LIKE ?)`;
      params.push(`%${search}%`, `%${search}%`);
    }
    const [rows] = await db.query(
      `SELECT * FROM off_app_customers WHERE ${where} ORDER BY created_at DESC`,
      params
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER GET /offapp', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/off-app-customers/:id/settle', verifyToken, isManager, async (req, res) => {
  log('MANAGER PUT /off-app-customers/:id/settle - id:', req.params.id);
  try {
    await db.query(
      `UPDATE off_app_customers SET status='settled', balance_due=0, last_updated_by=?, updated_at=NOW() WHERE id=?`,
      [req.user.id, req.params.id]
    );
    res.json({ success: true });
  } catch (err) {
    logErr('MANAGER PUT /off-app-customers/:id/settle', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/off-app-customers/:id/link', verifyToken, isManager, async (req, res) => {
  // ⚠️  Flutter sends 'registeredCustomerId' — server reads 'registeredUserId'
  // Accept BOTH keys for compatibility
  const registeredUserId = req.body.registeredUserId || req.body.registeredCustomerId;
  const offAppId  = parseInt(req.params.id);
  const managerId = req.user.id;
  log('MANAGER POST /off-app-customers/:id/link - offAppId:', offAppId, '| registeredUserId:', registeredUserId);
  if (!registeredUserId) return res.status(400).json({ success: false, message: 'registeredUserId required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    await conn.query(`UPDATE transactions SET customer_id=?, off_app_customer_id=NULL WHERE off_app_customer_id=?`,
      [registeredUserId, offAppId]);
    await conn.query(`UPDATE payments SET customer_id=?, off_app_customer_id=NULL WHERE off_app_customer_id=?`,
      [registeredUserId, offAppId]);
    await conn.query(`
      UPDATE off_app_customers SET status='linked', linked_user_id=?, last_updated_by=?, updated_at=NOW() WHERE id=?
    `, [registeredUserId, managerId, offAppId]);
    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'off_app_customer_linked', 'off_app_customer', ?, ?)
    `, [managerId, offAppId, `Off-app customer #${offAppId} linked to registered user #${registeredUserId}`]);

    await conn.commit();
    log('MANAGER POST /off-app-customers/:id/link SUCCESS');
    res.json({ success: true });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /off-app-customers/:id/link', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// Alias: Flutter calls /api/manager/offapp
app.post('/api/manager/offapp', verifyToken, isManager, async (req, res) => {
  req.url = '/api/manager/off-app-customers';
  const { fullName, phone, nickname, areaReference, items, totalAmount, dueDate, notes } = req.body;
  const managerId = req.user.id;
  if (!fullName) return res.status(400).json({ success: false, message: 'Name required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.query(`
      INSERT INTO off_app_customers
        (full_name, phone, nickname, area_reference, total_credit, balance_due, due_date, notes, recorded_by)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [fullName, phone||null, nickname||null, areaReference||null,
        totalAmount||0, totalAmount||0, dueDate||null, notes||null, managerId]);

    const offAppId = result.insertId;
    await conn.commit();
    log('MANAGER POST /offapp alias SUCCESS - offAppId:', offAppId);
    res.json({ success: true, data: { id: offAppId } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /offapp alias', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally { conn.release(); }
});

// ============================================================
// [MANAGER] RETURN PROCESSING  —  Screen 38
// ⚠️  search-return MUST be before /:id routes
// ENDPOINTS:
//   GET  /api/manager/transactions/search-return
//   GET  /api/manager/transactions/:id/return-detail
//   POST /api/manager/returns
// ============================================================
app.get('/api/manager/transactions/search-return', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
  log('MANAGER /transactions/search-return - q:', q);
  try {
    const like = `%${q}%`;
    const [rows] = await db.query(`
      SELECT t.id, t.txn_ref, t.total_amount, t.created_at, u.full_name AS customerName
      FROM transactions t
      LEFT JOIN users u ON u.id = t.customer_id
      WHERE t.is_return = 0 AND (t.txn_ref LIKE ? OR u.full_name LIKE ?)
      ORDER BY t.created_at DESC LIMIT 20
    `, [like, like]);
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /transactions/search-return', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.get('/api/manager/transactions/:id/return-detail', verifyToken, isManager, async (req, res) => {
  log('MANAGER /transactions/:id/return-detail - txnId:', req.params.id);
  try {
    const [[txn]] = await db.query(`
      SELECT t.*, u.full_name AS customerName
      FROM transactions t LEFT JOIN users u ON u.id=t.customer_id WHERE t.id=?
    `, [req.params.id]);
    const [items] = await db.query(`SELECT * FROM transaction_items WHERE transaction_id=?`, [req.params.id]);
    res.json({ success: true, data: { ...txn, items } });
  } catch (err) {
    logErr('MANAGER /transactions/:id/return-detail', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/returns', verifyToken, isManager, async (req, res) => {
  const { txnId, items } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /returns - txnId:', txnId, '| items:', items?.length);
  if (!txnId || !items?.length)
    return res.status(400).json({ success: false, message: 'txnId and items required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [[origTxn]] = await conn.query(`SELECT * FROM transactions WHERE id=?`, [txnId]);
    if (!origTxn) throw new Error('Transaction not found');

    let refundTotal = 0;
    for (const item of items) {
      const [[ti]] = await conn.query(`SELECT * FROM transaction_items WHERE id=?`, [item.txnItemId]);
      if (!ti) continue;
      const qty = parseFloat(item.returnQty);
      if (qty <= 0 || qty > parseFloat(ti.quantity_kg)) continue;
      const refundAmt = parseFloat((qty * parseFloat(ti.price_per_kg)).toFixed(2));
      refundTotal += refundAmt;

      if (ti.vendor_id) {
        await conn.query(`
          UPDATE vendor_stock SET sold_kg = sold_kg - ?
          WHERE vendor_id=? AND vegetable_id=? AND sold_kg >= ?
          ORDER BY intake_date ASC LIMIT 1
        `, [qty, ti.vendor_id, ti.vegetable_id, qty]);
      }
    }

    const returnRef = (await generateTxnRef()).replace('TXN', 'RTN');
    await conn.query(`
      INSERT INTO transactions
        (txn_ref, customer_id, type, total_amount, amount_paid, balance_due, status, is_return, original_txn_id, recorded_by)
      VALUES (?, ?, 'cash', ?, ?, 0, 'paid', 1, ?, ?)
    `, [returnRef, origTxn.customer_id, refundTotal, refundTotal, txnId, managerId]);

    if (origTxn.customer_id && origTxn.type === 'credit') {
      await conn.query(`
        UPDATE transactions
        SET balance_due = GREATEST(0, balance_due - ?),
            status = CASE WHEN GREATEST(0, balance_due - ?) = 0 THEN 'paid'
                         WHEN balance_due - ? < total_amount THEN 'partial'
                         ELSE status END
        WHERE id=?
      `, [refundTotal, refundTotal, refundTotal, txnId]);
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'return_processed', 'transaction', ?, ?)
    `, [managerId, txnId, `Return processed. Refund: Rs.${refundTotal}`]);

    await conn.commit();
    log('MANAGER POST /returns SUCCESS - refundTotal:', refundTotal, '| returnRef:', returnRef);
    res.json({ success: true, data: { refundTotal, returnRef } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /returns', err);
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// [MANAGER] VENDORS  —  Screens 39–42
// ⚠️  /vendors/search MUST be before /vendors/:id
// ENDPOINTS:
//   GET  /api/manager/vendors
//   GET  /api/manager/vendors/search?q=
//   POST /api/manager/vendor-stock
//   GET  /api/manager/vendors/:id
//   POST /api/manager/vendor-payouts
// ============================================================
app.get('/api/manager/vendors', verifyToken, isManager, async (req, res) => {
  log('MANAGER /vendors - managerId:', req.user.id);
  try {
    const [rows] = await db.query(`
      SELECT 
        u.id, u.unique_id, u.full_name, u.vendor_name, u.phone,
        COALESCE(SUM(vs.quantity_kg), 0)   AS totalBrought,
        COALESCE(SUM(vs.sold_kg), 0)       AS totalSold,
        COALESCE(SUM(vs.remaining_kg), 0)  AS totalRemaining,
        COALESCE(SUM(vp.amount_paid), 0)   AS totalPayout,
        COALESCE(ti_totals.totalGross, 0)      AS totalGross,
        COALESCE(ti_totals.totalCommission, 0) AS totalCommission,
        COALESCE(ti_totals.totalNetEarned, 0)  AS totalNetEarned
      FROM users u
      LEFT JOIN vendor_stock vs ON vs.vendor_id = u.id
      LEFT JOIN vendor_payouts vp ON vp.vendor_id = u.id
      LEFT JOIN (
        SELECT 
          vendor_id,
          SUM(line_total)     AS totalGross,
          SUM(commission_amt) AS totalCommission,
          SUM(vendor_net)     AS totalNetEarned
        FROM transaction_items
        WHERE vendor_id IS NOT NULL
        GROUP BY vendor_id
      ) ti_totals ON ti_totals.vendor_id = u.id
      WHERE u.role IN ('vendor', 'customer_vendor')
      GROUP BY u.id
      ORDER BY u.full_name
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /vendors', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.get('/api/manager/vendors/search', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
  log('MANAGER /vendors/search - q:', q);
  try {
    const like = `%${q}%`;
    const [rows] = await db.query(`
      SELECT id, unique_id, full_name, vendor_name, phone
      FROM users
      WHERE role IN ('vendor','customer_vendor')
        AND (full_name LIKE ? OR vendor_name LIKE ? OR unique_id LIKE ? OR phone LIKE ?)
      LIMIT 20
    `, [like, like, like, like]);
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /vendors/search', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/vendor-stock', verifyToken, isManager, async (req, res) => {
  const { vendorId, items } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /vendor-stock - vendorId:', vendorId, '| items:', items?.length);
  if (!vendorId || !items?.length)
    return res.status(400).json({ success: false, message: 'vendorId and items required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const ids = [];
    for (const item of items) {
      if (!item.vegetableId || !item.qtyKg) continue;
      const [[veg]] = await conn.query(`SELECT name FROM vegetables WHERE id=?`, [item.vegetableId]);
      const [result] = await conn.query(`
        INSERT INTO vendor_stock (vendor_id, vegetable_id, vegetable_name, quantity_kg, selling_price, recorded_by)
        VALUES (?, ?, ?, ?, ?, ?)
      `, [vendorId, item.vegetableId, veg?.name||'', item.qtyKg, item.sellingPricePerKg||0, managerId]);
      ids.push(result.insertId);
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'vendor_stock_added', 'vendor_stock', ?, ?)
    `, [managerId, vendorId, `Stock intake from vendor #${vendorId}. Items: ${ids.length}`]);

    await conn.commit();
    log('MANAGER POST /vendor-stock SUCCESS - ids:', ids);
    res.json({ success: true, data: { ids } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /vendor-stock', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

app.get('/api/manager/vendors/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER /vendors/:id - vendorId:', req.params.id);
  try {
    const [[vendor]] = await db.query(
      `SELECT id, unique_id, full_name, vendor_name, phone FROM users WHERE id = ?`,
      [req.params.id]
    );
    if (!vendor) return res.status(404).json({ success: false, message: 'Vendor not found' });

    const [stockHistory] = await db.query(`
      SELECT vs.*, v.name AS vegetable_name
      FROM vendor_stock vs
      LEFT JOIN vegetables v ON v.id = vs.vegetable_id
      WHERE vs.vendor_id = ?
      ORDER BY vs.intake_date DESC
    `, [req.params.id]);

    // ✅ Sales made where this vendor supplied the items
    const [salesHistory] = await db.query(`
      SELECT 
        ti.id, ti.vegetable_name AS itemName, ti.quantity_kg, ti.price_per_kg,
        ti.line_total, ti.commission_amt, ti.vendor_net,
        t.txn_ref, t.created_at,
        u.full_name AS customerName
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      LEFT JOIN users u ON u.id = t.customer_id
      WHERE ti.vendor_id = ?
      ORDER BY t.created_at DESC
      LIMIT 50
    `, [req.params.id]);

    const [payoutHistory] = await db.query(`
      SELECT vp.*, u.full_name AS paidByName
      FROM vendor_payouts vp
      JOIN users u ON u.id = vp.paid_by
      WHERE vp.vendor_id = ?
      ORDER BY vp.paid_at DESC
    `, [req.params.id]);

    const [[summary]] = await db.query(`
      SELECT
        COALESCE(SUM(quantity_kg), 0)  AS totalBrought,
        COALESCE(SUM(sold_kg), 0)      AS totalSold,
        COALESCE(SUM(remaining_kg), 0) AS totalRemaining
      FROM vendor_stock WHERE vendor_id = ?
    `, [req.params.id]);

    const [[financials]] = await db.query(`
      SELECT
        COALESCE(SUM(ti.line_total), 0)      AS totalGross,
        COALESCE(SUM(ti.commission_amt), 0)  AS totalCommission,
        COALESCE(SUM(ti.vendor_net), 0)      AS totalNetEarned,
        COALESCE(
          (SELECT SUM(amount_paid) FROM vendor_payouts WHERE vendor_id = ?), 0
        ) AS totalPaidOut
      FROM transaction_items ti
      WHERE ti.vendor_id = ?
    `, [req.params.id, req.params.id]);

    res.json({
      success: true,
      data: { vendor, stockHistory, salesHistory, payoutHistory, summary, financials }
    });
  } catch (err) {
    logErr('MANAGER /vendors/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/vendor-payouts', verifyToken, isManager, async (req, res) => {
  const { vendorId, amount, notes } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /vendor-payouts - vendorId:', vendorId, '| amount:', amount);
  if (!vendorId || !amount || amount <= 0)
    return res.status(400).json({ success: false, message: 'vendorId and amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [[fin]] = await conn.query(`
      SELECT
        COALESCE(SUM(ti.vendor_net), 0) AS totalNetEarned,
        COALESCE((SELECT SUM(amount_paid) FROM vendor_payouts WHERE vendor_id=?), 0) AS totalPaidOut
      FROM transaction_items ti WHERE ti.vendor_id=?
    `, [vendorId, vendorId]);

    const [[commRow]] = await conn.query(`SELECT commission_rate FROM shop_settings WHERE id=1`);
    const grossPay   = parseFloat(amount);
const netPay     = grossPay;   // commission already deducted at sale time
const commAmt    = 0;
const balBefore  = parseFloat((fin.totalNetEarned - fin.totalPaidOut).toFixed(2));
const balAfter   = parseFloat((balBefore - netPay).toFixed(2));

    await conn.query(`
      INSERT INTO vendor_payouts
        (vendor_id, gross_amount, commission_amt, net_amount, amount_paid, balance_before, balance_after, paid_by, notes)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [vendorId, grossPay, commAmt, netPay, netPay, balBefore, balAfter, managerId, notes||null]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'vendor_payout_given', 'vendor', ?, ?)
    `, [managerId, vendorId, `Payout Rs.${netPay} to vendor #${vendorId}. Commission: Rs.${commAmt}`]);

    await conn.commit();
    log('MANAGER POST /vendor-payouts SUCCESS - netPay:', netPay, '| balAfter:', balAfter);
    res.json({ success: true, data: { amountPaid: netPay, balanceBefore: balBefore, balanceAfter: balAfter } });
  } catch (err) {
    await conn.rollback();
    logErr('MANAGER POST /vendor-payouts', err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// [MANAGER] EMPLOYEES  —  Screens 43, 44, 45
// ENDPOINTS:
//   GET    /api/manager/employees
//   POST   /api/manager/employees
//   PUT    /api/manager/employees/:id
//   GET    /api/manager/employees/:id
//   POST   /api/manager/employees/:id/salary
//   DELETE /api/manager/employees/:id
// ============================================================
app.get('/api/manager/employees', verifyToken, isManager, async (req, res) => {
  log('MANAGER /employees - managerId:', req.user.id);
  try {
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active, u.created_at,
             s.monthly_amount AS currentSalary
      FROM users u
      LEFT JOIN salaries s ON s.user_id = u.id
        AND s.id = (SELECT id FROM salaries WHERE user_id = u.id ORDER BY created_at DESC LIMIT 1)
      WHERE u.role = 'employee' AND u.manager_id = ?
      ORDER BY u.is_active DESC, u.full_name
    `, [req.user.id]);
    log('MANAGER /employees - found:', rows.length);
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('MANAGER /employees', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/employees', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, nickname, salary } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /employees - fullName:', fullName, '| phone:', phone);
  if (!fullName || !phone)
    return res.status(400).json({ success: false, message: 'Name and phone required' });

  try {
    const [[existing]] = await db.query(`SELECT id FROM users WHERE phone=?`, [phone]);
    if (existing)
      return res.status(409).json({ success: false, message: 'Phone already registered' });

    const uniqueId   = await generateUniqueId('employee');
    const hashedPass = await bcrypt.hash(phone.slice(-4), 10);

    const [result] = await db.query(`
      INSERT INTO users (unique_id, full_name, phone, nickname, password, role, manager_id, added_by)
      VALUES (?, ?, ?, ?, ?, 'employee', ?, ?)
    `, [uniqueId, fullName, phone, nickname||null, hashedPass, managerId, managerId]);

    if (salary) {
      await db.query(`
        INSERT INTO salaries (user_id, monthly_amount, effective_from, set_by)
        VALUES (?, ?, CURDATE(), ?)
      `, [result.insertId, salary, managerId]);
    }

    await db.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'employee_added', 'user', ?, ?)
    `, [managerId, result.insertId, `Employee ${fullName} added by manager`]);

    log('MANAGER POST /employees SUCCESS - id:', result.insertId, '| uniqueId:', uniqueId);
    res.json({ success: true, data: { id: result.insertId, uniqueId } });
  } catch (err) {
    logErr('MANAGER POST /employees', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/employees/:id', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, nickname, salary } = req.body;
  const managerId = req.user.id;
  log('MANAGER PUT /employees/:id - employeeId:', req.params.id);
  try {
    const [[emp]] = await db.query(
      `SELECT * FROM users WHERE id=? AND manager_id=? AND role='employee'`,
      [req.params.id, managerId]
    );
    if (!emp) return res.status(404).json({ success: false, message: 'Employee not found' });

    await db.query(
      `UPDATE users SET full_name=?,phone=?,nickname=?,updated_at=NOW() WHERE id=?`,
      [fullName||emp.full_name, phone||emp.phone, nickname??emp.nickname, req.params.id]
    );

    if (salary) {
      await db.query(`
        INSERT INTO salaries (user_id, monthly_amount, effective_from, set_by)
        VALUES (?, ?, CURDATE(), ?)
      `, [req.params.id, salary, managerId]);
    }

    log('MANAGER PUT /employees/:id SUCCESS - id:', req.params.id);
    res.json({ success: true, message: 'Employee updated' });
  } catch (err) {
    logErr('MANAGER PUT /employees/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.get('/api/manager/employees/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER /employees/:id - employeeId:', req.params.id);
  try {
    const [[employee]] = await db.query(
      `SELECT * FROM users WHERE id=? AND manager_id=? AND role='employee'`,
      [req.params.id, req.user.id]
    );
    if (!employee) return res.status(404).json({ success: false, message: 'Employee not found' });
 
    const [salaryHistory] = await db.query(`
      SELECT sp.*, u.full_name AS paidByName
      FROM salary_payments sp JOIN users u ON u.id=sp.paid_by
      WHERE sp.user_id=? ORDER BY sp.paid_at DESC
    `, [req.params.id]);
 
    const [[currentSalary]] = await db.query(
      `SELECT * FROM salaries WHERE user_id=? ORDER BY id DESC LIMIT 1`,
      [req.params.id]
    );
 
    // ✅ FIX: Calculate total paid and total deductions
    const [[paymentSummary]] = await db.query(`
      SELECT
        COALESCE(SUM(CASE WHEN type != 'deduction' THEN amount ELSE 0 END), 0) AS totalPaid,
        COALESCE(SUM(CASE WHEN type = 'deduction'  THEN amount ELSE 0 END), 0) AS totalDeductions,
        COALESCE(SUM(CASE WHEN type = 'advance'    THEN amount ELSE 0 END), 0) AS totalAdvance,
        COALESCE(SUM(CASE WHEN type = 'salary'     THEN amount ELSE 0 END), 0) AS totalSalaryPaid
      FROM salary_payments WHERE user_id=?
    `, [req.params.id]);
 
    res.json({
      success: true,
      data: {
        employee,
        salaryHistory,
        currentSalary,
        paymentSummary  // ✅ NEW: totals for display
      }
    });
  } catch (err) {
    logErr('MANAGER /employees/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/employees/:id/salary', verifyToken, isManager, async (req, res) => {
  const { amount, type, notes } = req.body;
  const managerId = req.user.id;
  log('MANAGER POST /employees/:id/salary - employeeId:', req.params.id, '| type:', type, '| amount:', amount);
  if (!amount || amount <= 0)
    return res.status(400).json({ success: false, message: 'Valid amount required' });

  try {
    await db.query(`
      INSERT INTO salary_payments (user_id, amount, type, notes, paid_by)
      VALUES (?, ?, ?, ?, ?)
    `, [req.params.id, amount, type||'salary', notes||null, managerId]);

    await sendNotification({
      recipientId: req.params.id,
      type: 'salary_credited',
      title: 'Payment Received', titleUrdu: 'ادائیگی موصول',
      body: `Rs.${amount} (${type||'salary'}) has been credited`,
      bodyUrdu: `${amount} روپے (${type||'salary'}) جمع ہوئے`,
    });

    await db.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'salary_paid', 'user', ?, ?)
    `, [managerId, req.params.id, `${type||'Salary'} Rs.${amount} paid to employee #${req.params.id}`]);

    log('MANAGER POST /employees/:id/salary SUCCESS');
    res.json({ success: true, message: 'Payment recorded' });
  } catch (err) {
    logErr('MANAGER POST /employees/:id/salary', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.delete('/api/manager/employees/:id', verifyToken, isManager, async (req, res) => {
  log('MANAGER DELETE /employees/:id - employeeId:', req.params.id);
  try {
    const [[emp]] = await db.query(
      `SELECT id, full_name FROM users WHERE id=? AND manager_id=? AND role='employee'`,
      [req.params.id, req.user.id]
    );
    if (!emp) return res.status(404).json({ success: false, message: 'Employee not found' });

    await db.query(
      `UPDATE users SET is_active=0, removed_at=NOW(), removed_by=? WHERE id=?`,
      [req.user.id, req.params.id]
    );
    await db.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'employee_removed', 'user', ?, ?)
    `, [req.user.id, req.params.id, `Employee ${emp.full_name} removed by manager`]);

    log('MANAGER DELETE /employees/:id SUCCESS - name:', emp.full_name);
    res.json({ success: true, message: 'Employee removed' });
  } catch (err) {
    logErr('MANAGER DELETE /employees/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// [MANAGER] NOTIFICATIONS  —  Screen 46
// ⚠️  read-all MUST be before /:id/read
// ENDPOINTS:
//   GET /api/manager/notifications
//   PUT /api/manager/notifications/read-all
//   PUT /api/manager/notifications/:id/read
// ============================================================
app.get('/api/manager/notifications', verifyToken, isManager, async (req, res) => {
  log('MANAGER /notifications - managerId:', req.user.id);
  try {
    const [notifs]   = await db.query(
      `SELECT * FROM notifications WHERE recipient_id=? ORDER BY created_at DESC LIMIT 100`,
      [req.user.id]
    );
    const [[unread]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM notifications WHERE recipient_id=? AND is_read=0`,
      [req.user.id]
    );
    res.json({ success: true, data: notifs, unreadCount: unread.cnt });
  } catch (err) {
    logErr('MANAGER /notifications', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ⚠️  read-all BEFORE /:id/read
app.put('/api/manager/notifications/read-all', verifyToken, isManager, async (req, res) => {
  log('MANAGER /notifications/read-all - managerId:', req.user.id);
  try {
    await db.query('UPDATE notifications SET is_read=1 WHERE recipient_id=?', [req.user.id]);
    res.json({ success: true });
  } catch (err) {
    logErr('MANAGER /notifications/read-all', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/notifications/:id/read', verifyToken, isManager, async (req, res) => {
  log('MANAGER /notifications/:id/read - notifId:', req.params.id);
  try {
    await db.query(
      'UPDATE notifications SET is_read=1 WHERE id=? AND recipient_id=?',
      [req.params.id, req.user.id]
    );
    res.json({ success: true });
  } catch (err) {
    logErr('MANAGER /notifications/:id/read', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});


// ════════════════════════════════════════════════════════════════════════
//  REPORT ENDPOINTS  — paste these BEFORE app.listen() in server.js
//  All routes are  /api/owner/reports/*  and require owner token
// ════════════════════════════════════════════════════════════════════════

// ── MIDDLEWARE reuse (already defined in your server.js) ─────────────────
// verifyToken   → checks Bearer JWT
// isOwner       → checks req.user.role === 'owner'
// ─────────────────────────────────────────────────────────────────────────

// ════════════════════════════════════════════════════════════════════════
//  GET  /api/owner/reports/sales
//  Query params:
//    type        = cash | credit
//    isReturn    = 1
//    managerId   = <id>
//    from        = YYYY-MM-DD
//    to          = YYYY-MM-DD
// ════════════════════════════════════════════════════════════════════════
app.get('/api/owner/reports/sales', verifyToken, isOwner, async (req, res) => {
  const { type, isReturn, managerId, from, to } = req.query;
  try {
    let where  = 'WHERE 1=1';
    const vals = [];

    if (type)      { where += ' AND t.type = ?';         vals.push(type); }
    if (isReturn)  { where += ' AND t.is_return = 1'; }
    else           { where += ' AND t.is_return = 0'; }  // default: sales only
    if (managerId) { where += ' AND t.recorded_by = ?';  vals.push(managerId); }
    if (from)      { where += ' AND DATE(t.created_at) >= ?'; vals.push(from); }
    if (to)        { where += ' AND DATE(t.created_at) <= ?'; vals.push(to); }

    const [rows] = await db.query(`
      SELECT
        t.id,
        t.txn_ref,
        t.type,
        t.total_amount,
        t.amount_paid,
        t.balance_due,
        t.status,
        t.is_return,
        t.created_at,
        -- customer name (registered or off-app)
        COALESCE(cu.full_name, oa.full_name, 'Walk-in') AS customerName,
        -- recorded by
        u.full_name AS recordedByName,
        u.unique_id AS recordedByUniqueId,
        -- items summary (comma list)
        (SELECT GROUP_CONCAT(ti.vegetable_name, ' ', ti.quantity_kg, 'kg' SEPARATOR ', ')
          FROM transaction_items ti WHERE ti.transaction_id = t.id
        ) AS itemsSummary
      FROM transactions t
      LEFT JOIN users   cu ON cu.id = t.customer_id
      LEFT JOIN off_app_customers oa ON oa.id = t.off_app_customer_id
      LEFT JOIN users   u  ON u.id  = t.recorded_by
      ${where}
      ORDER BY t.created_at DESC
      LIMIT 500
    `, vals);

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('GET /reports/sales', err.message);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ════════════════════════════════════════════════════════════════════════
//  GET  /api/owner/reports/daily?date=YYYY-MM-DD
// ════════════════════════════════════════════════════════════════════════
app.get('/api/owner/reports/daily', verifyToken, isOwner, async (req, res) => {
  const date = req.query.date || new Date().toISOString().split('T')[0];
  try {
    // ── 1. Sales summary ─────────────────────────────────────────────
    const [[salesRow]] = await db.query(`
      SELECT
        COALESCE(SUM(total_amount), 0)                              AS totalRevenue,
        COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount END), 0) AS cashSales,
        COALESCE(SUM(CASE WHEN type='credit' THEN total_amount END), 0) AS creditSales,
        COUNT(*)                                                    AS totalTxns,
        COALESCE(SUM(CASE WHEN is_return=1   THEN total_amount END), 0) AS returnsAmount,
        SUM(is_return)                                              AS returnsCount
      FROM transactions
      WHERE DATE(created_at) = ? AND is_return = 0
    `, [date]);

    // returns on that date
    const [[returnsRow]] = await db.query(`
      SELECT
        COALESCE(SUM(total_amount),0) AS returnsAmount,
        COUNT(*) AS returnsCount
      FROM transactions
      WHERE DATE(created_at) = ? AND is_return = 1
    `, [date]);

    // ── 2. Payments received ──────────────────────────────────────────
    const [[payRow]] = await db.query(`
      SELECT COALESCE(SUM(amount),0) AS total
      FROM payments
      WHERE DATE(paid_at) = ?
    `, [date]);

    // ── 3. Vegetable-wise breakdown ───────────────────────────────────
    const [vegRows] = await db.query(`
      SELECT
        ti.vegetable_name,
        ROUND(SUM(ti.quantity_kg), 2)  AS totalKg,
        COALESCE(SUM(ti.line_total),0) AS totalRevenue
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      WHERE DATE(t.created_at) = ? AND t.is_return = 0
      GROUP BY ti.vegetable_name
      ORDER BY totalRevenue DESC
    `, [date]);

    // ── 4. Vendor summary ─────────────────────────────────────────────
    const [vendorRows] = await db.query(`
      SELECT
        ti.vendor_name                  AS vendorName,
        ROUND(SUM(ti.quantity_kg), 2)   AS kgSupplied,
        COALESCE(SUM(ti.line_total),0)  AS grossSales,
        COALESCE(SUM(ti.commission_amt),0) AS commission
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      WHERE DATE(t.created_at) = ? AND t.is_return = 0 AND ti.vendor_id IS NOT NULL
      GROUP BY ti.vendor_id, ti.vendor_name
      ORDER BY grossSales DESC
    `, [date]);

    // ── 5. Credit customers summary ───────────────────────────────────
    const [creditRows] = await db.query(`
      SELECT
        u.full_name AS name,
        COALESCE(SUM(t.balance_due),0) AS balance_due
      FROM transactions t
      JOIN users u ON u.id = t.customer_id
      WHERE t.type = 'credit' AND t.status != 'paid' AND t.is_return = 0
      GROUP BY t.customer_id
      ORDER BY balance_due DESC
      LIMIT 10
    `);

    const [[overdueRow]] = await db.query(`
      SELECT COUNT(DISTINCT customer_id) AS cnt
      FROM transactions
      WHERE type='credit' AND status!='paid' AND due_date < CURDATE() AND is_return=0
        AND customer_id IS NOT NULL
    `);

    const [[totalOutRow]] = await db.query(`
      SELECT COALESCE(SUM(balance_due),0) AS tot
      FROM transactions
      WHERE type='credit' AND status!='paid' AND is_return=0
    `);

    // ── 6. Manager activity ───────────────────────────────────────────
    const [mgrRows] = await db.query(`
      SELECT
        u.full_name AS managerName,
        COUNT(t.id) AS txnCount,
        COALESCE(SUM(t.total_amount),0) AS totalSales
      FROM transactions t
      JOIN users u ON u.id = t.recorded_by
      WHERE DATE(t.created_at) = ? AND t.is_return = 0
      GROUP BY t.recorded_by
      ORDER BY totalSales DESC
    `, [date]);

    // ── 7. Off-app updates (credit changes that day) ──────────────────
    const [offAppRows] = await db.query(`
      SELECT full_name, balance_due
      FROM off_app_customers
      WHERE DATE(updated_at) = ? AND balance_due > 0
      ORDER BY balance_due DESC
      LIMIT 10
    `, [date]);

    res.json({
      success: true,
      data: {
        date,
        sales: {
          totalRevenue:  salesRow.totalRevenue,
          cashSales:     salesRow.cashSales,
          creditSales:   salesRow.creditSales,
          totalTxns:     salesRow.totalTxns,
          returnsAmount: returnsRow.returnsAmount,
          returnsCount:  returnsRow.returnsCount,
        },
        paymentsReceived:   payRow.total,
        vegetableBreakdown: vegRows,
        vendorSummary:      vendorRows,
        creditCustomers:    creditRows,
        overdueCustomers:   overdueRow.cnt,
        totalOutstanding:   totalOutRow.tot,
        managerActivity:    mgrRows,
        offAppUpdates:      offAppRows,
      }
    });
  } catch (err) {
    console.error('GET /reports/daily', err.message);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ════════════════════════════════════════════════════════════════════════
//  GET  /api/owner/reports/activity
//  Query params:
//    managerId  = <id>
//    actionType = <enum value>
//    from       = YYYY-MM-DD
//    to         = YYYY-MM-DD
// ════════════════════════════════════════════════════════════════════════
app.get('/api/owner/reports/activity', verifyToken, isOwner, async (req, res) => {
  const { managerId, actionType, from, to } = req.query;
  try {
    let where  = 'WHERE 1=1';
    const vals = [];

    if (managerId)  { where += ' AND al.performed_by = ?'; vals.push(managerId); }
    if (actionType) { where += ' AND al.action_type = ?';  vals.push(actionType); }
    if (from)       { where += ' AND DATE(al.performed_at) >= ?'; vals.push(from); }
    if (to)         { where += ' AND DATE(al.performed_at) <= ?'; vals.push(to); }

    const [rows] = await db.query(`
      SELECT
        al.id,
        al.action_type,
        al.record_type,
        al.record_id,
        al.old_values,
        al.new_values,
        al.description,
        al.performed_at,
        u.full_name  AS performedByName,
        u.unique_id  AS performedByUniqueId
      FROM activity_log al
      LEFT JOIN users u ON u.id = al.performed_by
      ${where}
      ORDER BY al.performed_at DESC
      LIMIT 500
    `, vals);

    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('GET /reports/activity', err.message);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ════════════════════════════════════════════════════════════════════════
//  GET  /api/owner/reports/commission
//  Returns current rate + full change history
// ════════════════════════════════════════════════════════════════════════
app.get('/api/owner/reports/commission', verifyToken, isOwner, async (req, res) => {
  try {
    const [[settings]] = await db.query(
      `SELECT commission_rate FROM shop_settings WHERE id = 1`
    );
    const [history] = await db.query(`
      SELECT
        ch.id,
        ch.old_rate,
        ch.new_rate,
        ch.changed_at,
        u.full_name AS changedByName,
        u.unique_id AS changedByUniqueId
      FROM commission_history ch
      LEFT JOIN users u ON u.id = ch.changed_by
      ORDER BY ch.changed_at DESC
    `);

    res.json({
      success: true,
      data: {
        currentRate: settings ? settings.commission_rate : 5,
        history
      }
    });
  } catch (err) {
    console.error('GET /reports/commission', err.message);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ════════════════════════════════════════════════════════════════════════
//  PUT  /api/owner/reports/commission
//  Body: { rate: number }
//  Updates shop_settings AND logs to commission_history
// ════════════════════════════════════════════════════════════════════════
app.put('/api/owner/reports/commission', verifyToken, isOwner, async (req, res) => {
  const { rate } = req.body;
  const ownerId  = req.user.id;

  if (rate === undefined || isNaN(rate) || rate < 0 || rate > 100) {
    return res.status(400).json({ success: false, message: 'Invalid rate (0-100)' });
  }

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // get old rate
    const [[old]] = await conn.query(
      `SELECT commission_rate FROM shop_settings WHERE id = 1`
    );
    const oldRate = old ? parseFloat(old.commission_rate) : 5;

    // update shop settings
    await conn.query(
      `UPDATE shop_settings SET commission_rate = ?, updated_by = ? WHERE id = 1`,
      [rate, ownerId]
    );

    // record in commission_history
    await conn.query(
      `INSERT INTO commission_history (old_rate, new_rate, changed_by) VALUES (?, ?, ?)`,
      [oldRate, rate, ownerId]
    );

    // activity log
    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id,
        old_values, new_values, description)
      VALUES (?, 'commission_changed', 'shop_settings', 1, ?, ?, ?)
    `, [
      ownerId,
      JSON.stringify({ commission_rate: oldRate }),
      JSON.stringify({ commission_rate: rate }),
      `Commission rate changed from ${oldRate}% to ${rate}%`
    ]);

    await conn.commit();
    res.json({ success: true, message: 'Commission updated' });
  } catch (err) {
    await conn.rollback();
    console.error('PUT /reports/commission', err.message);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});



// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/dashboard  —  Screen 52
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/dashboard', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  log('CUSTOMER GET /dashboard - customerId:', customerId);
  try {
    // Basic user info — no is_vendor (check vendors table separately)
    const [[user]] = await db.query(
      `SELECT full_name AS fullName, unique_id AS uniqueId FROM users WHERE id=?`,
      [customerId]
    );
 
    // Check if this user is also a vendor (via vendors table)
    const [[vendorCheck]] = await db.query(
      `SELECT id FROM vendors WHERE user_id=? LIMIT 1`,
      [customerId]
    ).catch(() => [[null]]); // safe fallback if vendors table structure differs
    const isVendor = !!vendorCheck;
 
    // Outstanding balance — using 'type' not 'payment_type'
    const [[bal]] = await db.query(
      `SELECT 
         COALESCE(SUM(balance_due), 0) AS outstandingBalance,
         COALESCE(SUM(total_amount), 0) AS totalCreditPurchases
       FROM transactions
       WHERE customer_id=? AND type='credit' AND status != 'paid'`,
      [customerId]
    );
 
    // Total paid
    const [[paid]] = await db.query(
      `SELECT COALESCE(SUM(amount), 0) AS totalPaid FROM payments WHERE customer_id=?`,
      [customerId]
    );
 
    // Counts — guard is_return with IF EXISTS check
    const [[counts]] = await db.query(
      `SELECT COUNT(*) AS totalPurchases FROM transactions WHERE customer_id=?`,
      [customerId]
    );
 
    // Try to get return count — gracefully fallback
    let totalReturns = 0;
    try {
      const [[ret]] = await db.query(
        `SELECT COUNT(*) AS totalReturns FROM transactions WHERE customer_id=? AND is_return=1`,
        [customerId]
      );
      totalReturns = ret.totalReturns;
    } catch (_) { totalReturns = 0; }
 
    // Payment count
    const [[payCounts]] = await db.query(
      `SELECT COUNT(*) AS totalPayments FROM payments WHERE customer_id=?`,
      [customerId]
    );
 
    // Recent purchases — last 10, using 'type' column
    const [recentPurchases] = await db.query(
      `SELECT t.id, t.type AS payment_type, t.total_amount, t.amount_paid,
              t.balance_due, t.status, t.due_date, t.created_at,
              GROUP_CONCAT(ti.vegetable_name ORDER BY ti.id SEPARATOR ', ') AS items_summary
       FROM transactions t
       LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
       WHERE t.customer_id=?
       GROUP BY t.id
       ORDER BY t.created_at DESC
       LIMIT 10`,
      [customerId]
    );
 
    res.json({
      success: true,
      data: {
        ...user,
        isVendor,
        outstandingBalance: parseFloat(bal.outstandingBalance).toFixed(2),
        totalCreditPurchases: parseFloat(bal.totalCreditPurchases).toFixed(2),
        totalPaid: parseFloat(paid.totalPaid).toFixed(2),
        totalPurchases: counts.totalPurchases,
        totalReturns,
        totalPayments: payCounts.totalPayments,
        recentPurchases,
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /dashboard', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/transactions  —  Screen 53
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/transactions', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const { type, status, from, to, isReturn } = req.query;
  log('CUSTOMER GET /transactions - customerId:', customerId);
 
  const conditions = [`t.customer_id = ?`];
  const params = [customerId];
 
  // 'type' is the actual column (cash/credit)
  if (type) { conditions.push(`t.type = ?`); params.push(type); }
  if (status) { conditions.push(`t.status = ?`); params.push(status); }
  if (from) { conditions.push(`DATE(t.created_at) >= ?`); params.push(from); }
  if (to)   { conditions.push(`DATE(t.created_at) <= ?`); params.push(to); }
 
  // is_return guard — only add if column exists
  let hasIsReturn = true;
  if (isReturn !== undefined) {
    conditions.push(`t.is_return = ?`);
    params.push(isReturn === 'true' ? 1 : 0);
  }
 
  try {
    const [rows] = await db.query(
      `SELECT t.id, t.txn_ref, t.type AS payment_type, t.total_amount, t.amount_paid,
              t.balance_due, t.status, t.due_date, t.created_at,
              COALESCE(t.is_return, 0) AS is_return,
              u.full_name AS manager_name,
              GROUP_CONCAT(ti.vegetable_name ORDER BY ti.id SEPARATOR ', ') AS items_summary
       FROM transactions t
       LEFT JOIN users u ON u.id = t.recorded_by
       LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
       WHERE ${conditions.join(' AND ')}
       GROUP BY t.id
       ORDER BY t.created_at DESC`,
      params
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('CUSTOMER GET /transactions', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/transactions/:id  —  Screen 54
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/transactions/:id', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const txnId = parseInt(req.params.id);
  log('CUSTOMER GET /transactions/:id - txnId:', txnId);
  try {
    const [[txn]] = await db.query(
  `SELECT t.id, t.txn_ref, t.type AS payment_type, t.total_amount, t.amount_paid,
          t.balance_due, t.status, t.due_date, t.created_at,
          COALESCE(t.is_return, 0) AS is_return,
          u.full_name AS manager_name
   FROM transactions t
   LEFT JOIN users u ON u.id = t.recorded_by
   WHERE t.id=? AND t.customer_id=?`,
  [txnId, customerId]
);
 
    if (!txn) return res.status(404).json({ success: false, message: 'Transaction not found' });
 
    // Items with vendor tag (no commission per FR-12)
    // Safe version — no vendor join for now
// REPLACE THIS in the receipt endpoint:
const [items] = await db.query(
  `SELECT ti.vegetable_name, ti.quantity_kg, ti.price_per_kg, ti.line_total
   FROM transaction_items ti
   WHERE ti.transaction_id=?`,
  [txnId]
);
 
 
    res.json({
      success: true,
      data: {
        ...txn,
        items,
        amount_paid: parseFloat(txn.amount_paid || 0).toFixed(2),
        total_amount: parseFloat(txn.total_amount || 0).toFixed(2),
        balance_due: parseFloat(txn.balance_due || 0).toFixed(2),
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /transactions/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/transactions/:id/receipt  —  Screen 57 (single receipt)
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/transactions/:id/receipt', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const txnId = parseInt(req.params.id);
  log('CUSTOMER GET /transactions/:id/receipt - txnId:', txnId);
  try {
    const [[txn]] = await db.query(
      `SELECT t.*, t.type AS payment_type, u.full_name AS manager_name
       FROM transactions t
       LEFT JOIN users u ON u.id = t.recorded_by
       WHERE t.id=? AND t.customer_id=?`,
      [txnId, customerId]
    );
    if (!txn) return res.status(404).json({ success: false, message: 'Not found' });
 
    const [[customer]] = await db.query(
      `SELECT full_name AS customerName, unique_id AS uniqueId FROM users WHERE id=?`,
      [customerId]
    );
 
    // REPLACE WITH:
const [items] = await db.query(
  `SELECT ti.vegetable_name, ti.quantity_kg, ti.price_per_kg, ti.line_total
   FROM transaction_items ti
   WHERE ti.transaction_id=?`,
  [txnId]
);
 
    // Shop settings — try common column names
    let shopName = 'SabziDukan', shopPhone = '';
    try {
      const [[settings]] = await db.query(`SELECT * FROM settings LIMIT 1`);
      shopName = settings?.shop_name || settings?.shopName || 'SabziDukan';
      shopPhone = settings?.shop_phone || settings?.shopPhone || '';
    } catch (_) {}
 
    res.json({
      success: true,
      data: {
        shopName,
        shopPhone,
        customerName: customer.customerName,
        uniqueId: customer.uniqueId,
        txnRef: txn.txn_ref,
        totalAmount: parseFloat(txn.total_amount).toFixed(2),
        amountPaid: parseFloat(txn.amount_paid || 0).toFixed(2),
        outstandingBalance: parseFloat(txn.balance_due || 0).toFixed(2),
        paymentType: txn.payment_type,
        status: txn.status,
        managerName: txn.manager_name,
        items,
        generatedAt: new Date().toISOString(),
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /transactions/:id/receipt', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/dues  —  Screen 55
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/dues', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  log('CUSTOMER GET /dues - customerId:', customerId);
  try {
    // Use 'type' not 'payment_type'
    const [[bal]] = await db.query(
      `SELECT
         COALESCE(SUM(CASE WHEN status != 'paid' THEN balance_due ELSE 0 END), 0) AS outstandingBalance,
         COALESCE((SELECT SUM(amount) FROM payments WHERE customer_id=?), 0) AS totalPaid
       FROM transactions
       WHERE customer_id=? AND type='credit'`,
      [customerId, customerId]
    );
 
    // Unpaid / partial — 'type' column
    const [unpaid] = await db.query(
      `SELECT t.id, t.txn_ref, t.total_amount, t.amount_paid, t.balance_due AS remaining_amount,
              t.status, t.due_date, t.created_at,
              GROUP_CONCAT(ti.vegetable_name ORDER BY ti.id SEPARATOR ', ') AS items_summary
       FROM transactions t
       LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
       WHERE t.customer_id=? AND t.type='credit'
             AND t.status IN ('unpaid', 'partial')
       GROUP BY t.id
       ORDER BY t.due_date IS NULL ASC, t.due_date ASC, t.created_at DESC`,
      [customerId]
    );
 
    // Payment history
    const [paymentHistory] = await db.query(
      `SELECT p.id, p.amount, p.balance_before, p.balance_after,
              p.paid_at AS created_at, u.full_name AS manager_name
       FROM payments p
       LEFT JOIN users u ON u.id = p.received_by
       WHERE p.customer_id=?
       ORDER BY p.paid_at DESC`,
      [customerId]
    );
 
    res.json({
      success: true,
      data: {
        outstandingBalance: parseFloat(bal.outstandingBalance).toFixed(2),
        totalPaid: parseFloat(bal.totalPaid).toFixed(2),
        unpaidTransactions: unpaid,
        paymentHistory,
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /dues', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/payments  —  Screen 56
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/payments', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const { from, to } = req.query;
  log('CUSTOMER GET /payments - customerId:', customerId);
 
  const conditions = [`p.customer_id = ?`];
  const params = [customerId];
  if (from) { conditions.push(`DATE(p.paid_at) >= ?`); params.push(from); }
  if (to)   { conditions.push(`DATE(p.paid_at) <= ?`); params.push(to); }
 
  try {
    const [rows] = await db.query(
      `SELECT p.id, p.amount, p.balance_before, p.balance_after,
              p.paid_at AS created_at, u.full_name AS manager_name
       FROM payments p
       LEFT JOIN users u ON u.id = p.received_by
       WHERE ${conditions.join(' AND ')}
       ORDER BY p.paid_at DESC`,
      params
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('CUSTOMER GET /payments', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/receipt  —  Screen 57 (Full Dues Receipt)
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/receipt', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  log('CUSTOMER GET /receipt - customerId:', customerId);
  try {
    const [[customer]] = await db.query(
      `SELECT full_name AS customerName, unique_id AS uniqueId FROM users WHERE id=?`,
      [customerId]
    );
 
    const [[bal]] = await db.query(
      `SELECT COALESCE(SUM(CASE WHEN status != 'paid' THEN balance_due ELSE 0 END), 0) AS outstandingBalance
       FROM transactions
       WHERE customer_id=? AND type='credit'`,
      [customerId]
    );
 
    // Today's payments
    const [[todayPaid]] = await db.query(
      `SELECT COALESCE(SUM(amount), 0) AS amountPaidToday
       FROM payments
       WHERE customer_id=? AND DATE(paid_at) = CURDATE()`,
      [customerId]
    );
 
    // Today's new credit purchases
    const [[todayPurchases]] = await db.query(
      `SELECT COALESCE(SUM(total_amount), 0) AS newPurchases
       FROM transactions
       WHERE customer_id=? AND type='credit' AND DATE(created_at) = CURDATE()`,
      [customerId]
    );
 
    const previousBalance = parseFloat(bal.outstandingBalance)
      + parseFloat(todayPaid.amountPaidToday)
      - parseFloat(todayPurchases.newPurchases);
 
    // Unpaid list
    const [unpaidTxns] = await db.query(
      `SELECT t.id, t.txn_ref, t.total_amount, t.balance_due, t.due_date, t.created_at,
              GROUP_CONCAT(ti.vegetable_name SEPARATOR ', ') AS items_summary
       FROM transactions t
       LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
       WHERE t.customer_id=? AND t.type='credit' AND t.status IN ('unpaid', 'partial')
       GROUP BY t.id
       ORDER BY t.created_at`,
      [customerId]
    );
 
    let shopName = 'SabziDukan';
    try {
      const [[settings]] = await db.query(`SELECT * FROM settings LIMIT 1`);
      shopName = settings?.shop_name || settings?.shopName || 'SabziDukan';
    } catch (_) {}
 
    res.json({
      success: true,
      data: {
        shopName,
        customerName: customer.customerName,
        uniqueId: customer.uniqueId,
        previousBalance: Math.max(0, previousBalance).toFixed(2),
        newPurchases: parseFloat(todayPurchases.newPurchases).toFixed(2),
        amountPaidToday: parseFloat(todayPaid.amountPaidToday).toFixed(2),
        outstandingBalance: parseFloat(bal.outstandingBalance).toFixed(2),
        unpaidTransactions: unpaidTxns,
        generatedAt: new Date().toISOString(),
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /receipt', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/balance  —  Quick balance
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/balance', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  try {
    const [[bal]] = await db.query(
      `SELECT COALESCE(SUM(balance_due), 0) AS outstandingBalance
       FROM transactions
       WHERE customer_id=? AND type='credit' AND status != 'paid'`,
      [customerId]
    );
    res.json({ success: true, data: { outstandingBalance: parseFloat(bal.outstandingBalance).toFixed(2) } });
  } catch (err) {
    logErr('CUSTOMER GET /balance', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/notifications  —  Screen 58
// Run this first to find your actual column names:
//   DESCRIBE notifications;
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/notifications', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  log('CUSTOMER GET /notifications - customerId:', customerId);
  try {
    // First check what columns exist in notifications
    const [cols] = await db.query(`DESCRIBE notifications`);
    const colNames = cols.map(c => c.Field);
    log('Notifications columns:', colNames);
 
    // Build SELECT based on available columns
    const titleCol   = colNames.includes('title')   ? 'title'   : colNames.includes('subject') ? 'subject' : 'NULL AS title';
    const messageCol = colNames.includes('message')  ? 'message' : colNames.includes('body')    ? 'body'    : colNames.includes('content') ? 'content' : 'NULL AS message';
    const typeCol    = colNames.includes('type')     ? 'type'    : 'NULL AS type';
    const isReadCol  = colNames.includes('is_read')  ? 'is_read' : '1 AS is_read';
    const userCol    = colNames.includes('user_id')  ? 'user_id' : colNames.includes('recipient_id') ? 'recipient_id' : 'user_id';
 
    const [rows] = await db.query(
      `SELECT id, ${typeCol}, ${titleCol}, ${messageCol}, ${isReadCol}, created_at
       FROM notifications
       WHERE ${userCol}=?
       ORDER BY created_at DESC
       LIMIT 50`,
      [customerId]
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('CUSTOMER GET /notifications', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/customer/notifications/read-all
// ─────────────────────────────────────────────────────────────────────────────
app.put('/api/customer/notifications/read-all', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  try {
    // Try both user_id and recipient_id
    try {
      await db.query(
        `UPDATE notifications SET is_read=1 WHERE user_id=? AND is_read=0`,
        [customerId]
      );
    } catch (_) {
      await db.query(
        `UPDATE notifications SET is_read=1 WHERE recipient_id=? AND is_read=0`,
        [customerId]
      );
    }
    res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER PUT /notifications/read-all', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/customer/notifications/:id/read
// ─────────────────────────────────────────────────────────────────────────────
app.put('/api/customer/notifications/:id/read', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const notifId = parseInt(req.params.id);
  try {
    try {
      await db.query(
        `UPDATE notifications SET is_read=1 WHERE id=? AND user_id=?`,
        [notifId, customerId]
      );
    } catch (_) {
      await db.query(
        `UPDATE notifications SET is_read=1 WHERE id=? AND recipient_id=?`,
        [notifId, customerId]
      );
    }
    res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER PUT /notifications/:id/read', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/profile  —  Screen 59
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/profile', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  log('CUSTOMER GET /profile - customerId:', customerId);
  try {
    const [[user]] = await db.query(
      `SELECT full_name AS fullName, unique_id AS uniqueId,
        phone, nickname, created_at AS createdAt, role
 FROM users WHERE id = ?`,
      [customerId]
    );
    if (!user) return res.status(404).json({ success: false, message: 'User not found' });
 
    // Check vendor status via vendors table
    const isVendor = req.user.role === 'vendor' || req.user.role === 'customer_vendor';
 
    res.json({ success: true, data: { ...user, isVendor } });
  } catch (err) {
    logErr('CUSTOMER GET /profile', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/customer/profile
// ─────────────────────────────────────────────────────────────────────────────
app.put('/api/customer/profile', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  const { fullName, nickname } = req.body;
  try {
    const updates = [];
    const params = [];
    if (fullName) { updates.push('full_name=?'); params.push(fullName); }
    if (nickname !== undefined) { updates.push('nickname=?'); params.push(nickname); }
    if (!updates.length)
      return res.status(400).json({ success: false, message: 'Nothing to update' });
    params.push(customerId);
    await db.query(`UPDATE users SET ${updates.join(',')} WHERE id=?`, params);
    res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER PUT /profile', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/customer/change-password  —  Screen 59
// ─────────────────────────────────────────────────────────────────────────────
app.put('/api/customer/change-password', verifyToken, isCustomer, async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  const customerId = req.user.id;
  log('CUSTOMER PUT /change-password - customerId:', customerId);
  if (!currentPassword || !newPassword)
    return res.status(400).json({ success: false, message: 'Both passwords required' });
  if (newPassword.length < 6)
    return res.status(400).json({ success: false, message: 'New password must be at least 6 characters' });
  try {
    const [[user]] = await db.query(`SELECT password FROM users WHERE id=?`, [customerId]);
    const match = await bcrypt.compare(currentPassword, user.password);
    if (!match)
      return res.status(401).json({ success: false, message: 'Current password is incorrect' });
    const hashed = await bcrypt.hash(newPassword, 10);
    await db.query(`UPDATE users SET password=? WHERE id=?`, [hashed, customerId]);
    log('CUSTOMER PUT /change-password SUCCESS - customerId:', customerId);
    res.json({ success: true });
  } catch (err) {
    logErr('CUSTOMER PUT /change-password', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});
 
// ─────────────────────────────────────────────────────────────────────────────
// GET /api/customer/summary
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/customer/summary', verifyToken, isCustomer, async (req, res) => {
  const customerId = req.user.id;
  try {
    const [[bal]] = await db.query(
      `SELECT COALESCE(SUM(balance_due), 0) AS outstandingBalance FROM transactions
       WHERE customer_id=? AND type='credit' AND status != 'paid'`,
      [customerId]
    );
    let overdueCount = 0;
    try {
      const [[counts]] = await db.query(
        `SELECT COUNT(*) AS overdueCount FROM transactions
         WHERE customer_id=? AND type='credit'
               AND status != 'paid' AND due_date < CURDATE()`,
        [customerId]
      );
      overdueCount = counts.overdueCount;
    } catch (_) {}
 
    res.json({
      success: true,
      data: {
        outstandingBalance: parseFloat(bal.outstandingBalance).toFixed(2),
        overdueCount,
      },
    });
  } catch (err) {
    logErr('CUSTOMER GET /summary', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SABZIDUKAN — VENDOR SELF-SERVICE BACKEND ENDPOINTS
// Screens 60–65 (vendor/* routes)
// CRITICAL FR-12: Commission NEVER returned in any response
// Tables used: vendor_stock, vendor_payouts, transaction_items,
//              users, payments (via vendor_payouts)
//
// FIXES APPLIED:
//   1. isVendor middleware now actually verifies the user has
//      vendor_stock records OR role='vendor' (was just next())
//   2. All vendor routes now use isVendor middleware
//   3. /api/vendor/profile — isAlsoCustomer now checks both
//      transactions AND vendor_stock (more reliable dual-role check)
//   4. /api/customer/profile — added isVendor field so
//      customer_profile.dart can show "Switch to Vendor View"
//   5. MOUNT ROUTERS section — added vendor route registration
//      (was missing, causing all /api/vendor/* to 404)
// ============================================================

// ─────────────────────────────────────────────────────────────
// isVendor MIDDLEWARE
// Paste this near your isCustomer/isManager middleware
// ─────────────────────────────────────────────────────────────
const isVendor = async (req, res, next) => {
  try {
    // Allow if role is vendor, OR if they have any vendor_stock records
    // (covers dual-role users who registered as customer+vendor)
if (req.user.role === 'vendor' || req.user.role === 'customer_vendor') return next();
    const [[check]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM vendor_stock WHERE vendor_id = ?`,
      [req.user.id]
    );
    if (check.cnt > 0) return next();
    return res.status(403).json({ success: false, message: 'Vendor access required' });
  } catch (err) {
    logErr('isVendor middleware', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
};

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/dashboard  —  Screen 60
// Returns: vendorName, vendorId, totalRemainingKg, todaySoldKg,
//          pendingPayout, totalReceived, activeStock[]
// NEVER returns: commission_rate, commission_amt
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/dashboard', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  log('VENDOR GET /dashboard - vendorId:', vendorId);
  try {
    // Vendor profile
    const [[user]] = await db.query(
      `SELECT full_name AS vendorName, unique_id AS vendorId FROM users WHERE id=?`,
      [vendorId]
    );

    // Total remaining kg across all stock
    const [[stockSummary]] = await db.query(
      `SELECT
         COALESCE(SUM(remaining_kg), 0) AS totalRemainingKg,
         COALESCE(SUM(quantity_kg),  0) AS totalBroughtKg,
         COALESCE(SUM(sold_kg),      0) AS totalSoldKg
       FROM vendor_stock
       WHERE vendor_id = ?`,
      [vendorId]
    );

    // Today sold kg — from transaction_items joined to transactions
    const [[todaySales]] = await db.query(
      `SELECT COALESCE(SUM(ti.quantity_kg), 0) AS todaySoldKg
       FROM transaction_items ti
       INNER JOIN transactions t ON t.id = ti.transaction_id
       WHERE ti.vendor_id = ? AND DATE(t.created_at) = CURDATE()`,
      [vendorId]
    );

    // Total net earnings (vendor_net — commission already deducted, FR-12)
    const [[earningsSummary]] = await db.query(
      `SELECT COALESCE(SUM(vendor_net), 0) AS totalNetEarnings
       FROM transaction_items
       WHERE vendor_id = ?`,
      [vendorId]
    );

    // Total received via payouts
    const [[payoutSummary]] = await db.query(
  `SELECT COALESCE(SUM(amount_paid), 0) AS totalReceived
   FROM vendor_payouts
   WHERE vendor_id = ?`,
  [vendorId]
);

    const pendingPayout = Math.max(
      0,
      parseFloat(earningsSummary.totalNetEarnings) -
        parseFloat(payoutSummary.totalReceived)
    );

    // Active stock list for dashboard widget
    const [activeStock] = await db.query(
      `SELECT id, vegetable_name, quantity_kg, sold_kg, remaining_kg, status, intake_date
       FROM vendor_stock
       WHERE vendor_id = ? AND status = 'active'
       ORDER BY intake_date DESC`,
      [vendorId]
    );

    res.json({
      success: true,
      data: {
        vendorName:       user.vendorName,
        vendorId:         user.vendorId,
        totalRemainingKg: parseFloat(stockSummary.totalRemainingKg).toFixed(2),
        totalBroughtKg:   parseFloat(stockSummary.totalBroughtKg).toFixed(2),
        totalSoldKg:      parseFloat(stockSummary.totalSoldKg).toFixed(2),
        todaySoldKg:      parseFloat(todaySales.todaySoldKg).toFixed(2),
        pendingPayout:    parseFloat(pendingPayout).toFixed(2),
        totalReceived:    parseFloat(payoutSummary.totalReceived).toFixed(2),
        activeStock,
      },
    });
  } catch (err) {
    logErr('VENDOR GET /dashboard', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/stock  —  Screen 61
// Returns list of all vendor_stock entries for this vendor
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/stock', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  const { status } = req.query;
  log('VENDOR GET /stock - vendorId:', vendorId);

  const conditions = [`vendor_id = ?`];
  const params = [vendorId];
  if (status && status !== 'all') {
    conditions.push(`status = ?`);
    params.push(status);
  }

  try {
    const [rows] = await db.query(
      `SELECT id, vegetable_name, quantity_kg, sold_kg, returned_kg,
              remaining_kg, selling_price, status, intake_date, notes
       FROM vendor_stock
       WHERE ${conditions.join(' AND ')}
       ORDER BY intake_date DESC`,
      params
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    logErr('VENDOR GET /stock', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/stock/:id  —  Screen 62
// Returns deep detail: stock summary + daily sales breakdown
// NEVER returns commission info
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/stock/:id', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  const stockId = parseInt(req.params.id);
  log('VENDOR GET /stock/:id - stockId:', stockId, 'vendorId:', vendorId);
  try {
    // Must belong to this vendor
    const [[stock]] = await db.query(
      `SELECT id, vegetable_name, quantity_kg, sold_kg, returned_kg,
              remaining_kg, selling_price, status, intake_date, notes
       FROM vendor_stock
       WHERE id = ? AND vendor_id = ?`,
      [stockId, vendorId]
    );

    if (!stock) {
      return res.status(404).json({ success: false, message: 'Stock not found' });
    }

    // Net earnings for this stock entry (vendor_net — NO commission, FR-12)
    const [[earns]] = await db.query(
      `SELECT COALESCE(SUM(ti.vendor_net),   0) AS netEarnings,
              COALESCE(SUM(ti.quantity_kg),  0) AS totalSoldKg
       FROM transaction_items ti
       WHERE ti.vendor_id = ? AND ti.vegetable_name = ?`,
      [vendorId, stock.vegetable_name]
    );

    // Daily sales breakdown
    const [dailySales] = await db.query(
      `SELECT DATE(t.created_at)              AS sale_date,
              COALESCE(SUM(ti.quantity_kg), 0) AS sold_kg,
              COALESCE(SUM(ti.vendor_net),  0) AS net_amount
       FROM transaction_items ti
       INNER JOIN transactions t ON t.id = ti.transaction_id
       WHERE ti.vendor_id = ? AND ti.vegetable_name = ?
       GROUP BY DATE(t.created_at)
       ORDER BY sale_date DESC`,
      [vendorId, stock.vegetable_name]
    );

    // Return date if stock was returned
    let returnDate = null;
    if (parseFloat(stock.returned_kg) > 0) {
      try {
  const [[returnLog]] = await db.query(
    `SELECT performed_at AS created_at FROM activity_log
     WHERE action_type = 'vendor_stock_returned'
       AND record_type = 'vendor_stock'
       AND record_id = ?
     ORDER BY performed_at DESC LIMIT 1`,
    [stockId]
  );
  returnDate = returnLog?.created_at || null;
} catch (_) { returnDate = null; }
    }

    res.json({
      success: true,
      data: {
        ...stock,
        netEarnings:  parseFloat(earns.netEarnings).toFixed(2),
        totalSoldKg:  parseFloat(earns.totalSoldKg).toFixed(2),
        dailySales,
        return_date:  returnDate,
      },
    });
  } catch (err) {
    logErr('VENDOR GET /stock/:id', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/earnings  —  Screen 63 + 64
// Returns: totalNetEarnings, pendingPayout, totalPaid,
//          earningsByVegetable[], payouts[]
// NEVER returns: commission_rate, commission_amt
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/earnings', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  log('VENDOR GET /earnings - vendorId:', vendorId);
  try {
    // Total net earnings
    const [[totals]] = await db.query(
      `SELECT
         COALESCE(SUM(vendor_net),   0) AS totalNetEarnings,
         COALESCE(SUM(quantity_kg),  0) AS totalKgSold
       FROM transaction_items
       WHERE vendor_id = ?`,
      [vendorId]
    );

    // Total received via payouts
    const [[payoutTotals]] = await db.query(
  `SELECT COALESCE(SUM(amount_paid), 0) AS totalPaid
   FROM vendor_payouts
   WHERE vendor_id = ?`,
  [vendorId]
);

    const pendingPayout = Math.max(
      0,
      parseFloat(totals.totalNetEarnings) - parseFloat(payoutTotals.totalPaid)
    );

    // Per-vegetable breakdown — NO commission (FR-12)
    const [earningsByVegetable] = await db.query(
      `SELECT vegetable_name,
              COALESCE(SUM(quantity_kg), 0) AS total_kg_sold,
              COALESCE(SUM(vendor_net),  0) AS net_earnings
       FROM transaction_items
       WHERE vendor_id = ?
       GROUP BY vegetable_name
       ORDER BY net_earnings DESC`,
      [vendorId]
    );

    // Payout history — Screen 64
    const [payouts] = await db.query(
  `SELECT vp.id, vp.amount_paid AS amount, vp.balance_after, vp.notes,
          vp.paid_at AS created_at, u.full_name AS manager_name
   FROM vendor_payouts vp
   LEFT JOIN users u ON u.id = vp.paid_by
   WHERE vp.vendor_id = ?
   ORDER BY vp.paid_at DESC`,
  [vendorId]
);

    res.json({
      success: true,
      data: {
        totalNetEarnings:    parseFloat(totals.totalNetEarnings).toFixed(2),
        totalKgSold:         parseFloat(totals.totalKgSold).toFixed(2),
        totalPaid:           parseFloat(payoutTotals.totalPaid).toFixed(2),
        pendingPayout:       parseFloat(pendingPayout).toFixed(2),
        earningsByVegetable,
        payouts,
      },
    });
  } catch (err) {
    logErr('VENDOR GET /earnings', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/profile  —  Screen 65
// FIX: isAlsoCustomer now checks vendor_stock AND transactions
//      to correctly handle dual-role users who may have 0 transactions
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/profile', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  log('VENDOR GET /profile - vendorId:', vendorId);
  try {
    const [[user]] = await db.query(
      `SELECT full_name AS vendorName, unique_id AS vendorId,
              phone, nickname, created_at AS createdAt
       FROM users WHERE id = ?`,
      [vendorId]
    );
    if (!user) return res.status(404).json({ success: false, message: 'Not found' });

    // FIX: check role column directly — most reliable for dual-role
    // A user registered with "also a vendor" gets role='customer' but
    // has vendor_stock records. We check both to be safe.
    const [[roleCheck]] = await db.query(
      `SELECT role FROM users WHERE id = ?`,
      [vendorId]
    );
    const [[txnCheck]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM transactions WHERE customer_id = ?`,
      [vendorId]
    );
    // isAlsoCustomer = true if they have customer transactions OR role contains customer
    const isAlsoCustomer =
  txnCheck.cnt > 0 || roleCheck.role === 'customer' || roleCheck.role === 'customer_vendor';

    res.json({
      success: true,
      data: { ...user, isAlsoCustomer },
    });
  } catch (err) {
    logErr('VENDOR GET /profile', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/vendor/payout/:id/receipt  —  Screen 64 (Payout Receipt)
// NEVER shows commission (FR-12)
// ─────────────────────────────────────────────────────────────────────────────
app.get('/api/vendor/payout/:id/receipt', verifyToken, isVendor, async (req, res) => {
  const vendorId = req.user.id;
  const payoutId = parseInt(req.params.id);
  log('VENDOR GET /payout/:id/receipt - payoutId:', payoutId);
  try {
    const [[payout]] = await db.query(
  `SELECT vp.id, vp.amount_paid AS amount, vp.balance_after, vp.notes,
          vp.paid_at AS created_at, u.full_name AS managerName
   FROM vendor_payouts vp
   LEFT JOIN users u ON u.id = vp.paid_by
   WHERE vp.id = ? AND vp.vendor_id = ?`,
  [payoutId, vendorId]
);
    if (!payout) return res.status(404).json({ success: false, message: 'Payout not found' });

    const [[vendor]] = await db.query(
      `SELECT full_name AS vendorName, unique_id AS vendorId FROM users WHERE id = ?`,
      [vendorId]
    );

    // Vegetables sold up to this payout date
    const [vegetables] = await db.query(
      `SELECT ti.vegetable_name,
              COALESCE(SUM(ti.quantity_kg), 0) AS total_kg,
              COALESCE(SUM(ti.vendor_net),  0) AS net_earned
       FROM transaction_items ti
       INNER JOIN transactions t ON t.id = ti.transaction_id
       WHERE ti.vendor_id = ? AND DATE(t.created_at) <= DATE(?)
       GROUP BY ti.vegetable_name`,
      [vendorId, payout.created_at]
    );

    // Total earned up to payout date
    const [[earnedByDate]] = await db.query(
      `SELECT COALESCE(SUM(ti.vendor_net), 0) AS totalEarned
       FROM transaction_items ti
       INNER JOIN transactions t ON t.id = ti.transaction_id
       WHERE ti.vendor_id = ? AND DATE(t.created_at) <= DATE(?)`,
      [vendorId, payout.created_at]
    );

    let shopName = 'SabziDukan';
    try {
      const [[settings]] = await db.query(`SELECT * FROM shop_settings LIMIT 1`);
      shopName = settings?.shop_name || settings?.shopName || 'SabziDukan';
    } catch (_) {}

    res.json({
      success: true,
      data: {
        shopName,
        vendorName:       vendor.vendorName,
        vendorId:         vendor.vendorId,
        managerName:      payout.managerName,
        payoutDate:       payout.created_at,
        vegetables,
        totalEarned:      parseFloat(earnedByDate.totalEarned).toFixed(2),
        amountPaid:       parseFloat(payout.amount).toFixed(2),
        remainingBalance: parseFloat(payout.balance_after || 0).toFixed(2),
        notes:            payout.notes,
        // commission: NEVER included (FR-12)
      },
    });
  } catch (err) {
    logErr('VENDOR GET /payout/:id/receipt', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// FIX: Add isVendor field to /api/customer/profile
// So customer_profile.dart knows to show "Switch to Vendor View" button.
// Find your existing GET /api/customer/profile route and update the
// SELECT query and response to include isVendor as shown below:
//
// FIND this in your customer router:
//   app.get('/api/customer/profile', verifyToken, ...)
//
// UPDATE the SELECT to add is_vendor column, OR add this check:
// ─────────────────────────────────────────────────────────────────────────────
//
//   const [[vendorCheck]] = await db.query(
//     `SELECT COUNT(*) AS cnt FROM vendor_stock WHERE vendor_id = ?`,
//     [customerId]
//   );
//   const isVendor = vendorCheck.cnt > 0;
//
//   res.json({
//     success: true,
//     data: { ...profile, isVendor },   // ← ADD isVendor here
//   });
//
// ─────────────────────────────────────────────────────────────────────────────


// ============================================================
// MOUNT ROUTERS
// ============================================================
app.use('/api/auth',     authRouter);
app.use('/api/customer', customerRouter);
app.use('/api/owner',    ownerRouter);
// NOTE: vendor routes above are inline app.get() calls so they
// don't need a separate router mount — they are already registered.
// If you ever move them to a vendorRouter file, add:
//   app.use('/api/vendor', vendorRouter);

// ============================================================
// HEALTH CHECK
// ============================================================
app.get('/api/health', (req, res) => {
  res.json({
    success: true,
    message: 'SabziDukan API running ✅',
    timestamp: new Date().toISOString(),
  });
});

// ============================================================
// 404 FALLBACK
// ============================================================
app.use((req, res) => {
  log('404 -', req.method, req.path);
  res.status(404).json({
    success: false,
    message: `Route ${req.method} ${req.path} not found`,
  });
});

// ============================================================
// START SERVER
// ============================================================
const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`🚀 SabziDukan Server is running on port ${PORT}`);
  console.log(`🔧 Debug mode: ${DEBUG ? 'ON' : 'OFF'} (set DEBUG=true in .env to enable)`);
});