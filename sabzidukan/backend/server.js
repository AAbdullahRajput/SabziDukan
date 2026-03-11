// ============================================================
// SABZIDUKAN — COMPLETE SINGLE-FILE SERVER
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

// ============================================================
// DATABASE
// ============================================================
const pool = mysql.createPool({
  host:             process.env.DB_HOST,
  user:             process.env.DB_USER,
  password:         process.env.DB_PASSWORD,
  database:         process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit:  10,
  queueLimit:       0,
});
const db = pool.promise();

db.getConnection()
  .then(() => console.log('✅ MySQL Connected'))
  .catch((err) => console.error('❌ DB Connection Failed:', err.message));

// ============================================================
// FIREBASE ADMIN
// ============================================================
const serviceAccount = require('./config/sabzidukan-7ed15-firebase-adminsdk-fbsvc-8fe978ca31.json');
if (!admin.apps.length) {
  admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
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
  } catch (err) { console.error('logActivity error:', err.message); }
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
  } catch (err) { console.error('sendNotification error:', err.message); }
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
  } catch (err) { console.error('notifyOwner error:', err.message); }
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
  return `${prefix}-${String(nextNum).padStart(4, '0')}`;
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
  return `TXN-${today}-${String(nextNum).padStart(3, '0')}`;
};

// ============================================================
// USER MODEL HELPERS
// ============================================================
const getUserByPhone = async (phone) => {
  const [r] = await db.execute('SELECT * FROM users WHERE phone = ?', [phone]); return r[0];
};
const getUserByUniqueId = async (uid) => {
  const [r] = await db.execute('SELECT * FROM users WHERE unique_id = ?', [uid]); return r[0];
};
const phoneExists = async (phone) => {
  const [r] = await db.execute('SELECT id FROM users WHERE phone = ?', [phone]); return r.length > 0;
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
  if (!authHeader || !authHeader.startsWith('Bearer '))
    return res.status(401).json({ success: false, message: 'No token provided' });
  try {
    req.user = jwt.verify(authHeader.split(' ')[1], process.env.JWT_SECRET);
    next();
  } catch {
    return res.status(401).json({ success: false, message: 'Invalid or expired token' });
  }
};

// ── Role Guards ───────────────────────────────────────────────
const isOwner = (req, res, next) =>
  req.user.role === 'owner'
    ? next()
    : res.status(403).json({ success: false, message: 'Owner access only' });

const isManager = (req, res, next) =>
  ['owner', 'manager'].includes(req.user.role)
    ? next()
    : res.status(403).json({ success: false, message: 'Manager/Owner only' });

const isCustomer = (req, res, next) =>
  ['customer', 'customer_vendor'].includes(req.user.role)
    ? next()
    : res.status(403).json({ success: false, message: 'Customer access only' });

// ── Validation Helpers ────────────────────────────────────────
const handleValidationErrors = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty())
    return res.status(400).json({ success: false, message: errors.array()[0].msg });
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
const authRouter = express.Router();

// POST /api/auth/register
authRouter.post('/register', validateRegister, async (req, res) => {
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

    return res.status(201).json({
      success: true,
      message: 'Account created successfully',
      data: { uniqueId, fullName, phone, nickname, role, token },
    });
  } catch (err) {
    console.error('register:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// POST /api/auth/login
authRouter.post('/login', validateLogin, async (req, res) => {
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
    console.error('login:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// POST /api/auth/reset-password
authRouter.post('/reset-password', async (req, res) => {
  try {
    const { phone, newPassword, firebaseToken } = req.body;
    if (!phone || !newPassword || !firebaseToken)
      return res.status(400).json({ success: false, message: 'phone, newPassword, and firebaseToken are required' });
    if (newPassword.length < 6)
      return res.status(400).json({ success: false, message: 'Password must be at least 6 characters' });

    let decodedToken;
    try {
      decodedToken = await admin.auth().verifyIdToken(firebaseToken);
    } catch {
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
    return res.json({ success: true, message: 'Password reset successfully' });
  } catch (err) {
    console.error('resetPassword:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// CUSTOMER ROUTES  —  /api/customer
// ============================================================
const customerRouter = express.Router();
customerRouter.use(verifyToken, isCustomer);

// GET /api/customer/profile
customerRouter.get('/profile', async (req, res) => {
  try {
    const [[customer]] = await db.query(
      `SELECT
         u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.role,
         u.vendor_name, u.is_active, u.lang_pref, u.created_at, u.last_login,
         COALESCE(
           (SELECT SUM(t.balance_due) FROM transactions t
            WHERE t.customer_id = u.id AND t.status IN ('unpaid','partial') AND t.is_return = 0), 0
         ) AS outstandingBalance,
         (SELECT COUNT(*) FROM transactions t
          WHERE t.customer_id = u.id AND t.is_return = 0)                           AS totalPurchases,
         (SELECT COALESCE(SUM(t.total_amount), 0) FROM transactions t
          WHERE t.customer_id = u.id AND t.is_return = 0)                           AS totalBought,
         (SELECT COALESCE(SUM(p.amount), 0) FROM payments p
          WHERE p.customer_id = u.id)                                               AS totalPaid,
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
    console.error('customer/profile:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/customer/profile
customerRouter.put('/profile', async (req, res) => {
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
      performedBy: req.user.id,
      actionType:  'customer_self_update',
      recordType:  'users',
      recordId:    req.user.id,
      oldValues:   { full_name: old.full_name, nickname: old.nickname },
      newValues:   { full_name: newFullName,   nickname: newNickname },
      description: `Customer ${req.user.uniqueId} updated their own profile`,
    });
    return res.json({ success: true, message: 'Profile updated successfully' });
  } catch (err) {
    console.error('customer/profile PUT:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/customer/change-password
customerRouter.put('/change-password', async (req, res) => {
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
      performedBy: req.user.id,
      actionType:  'password_changed',
      recordType:  'users',
      recordId:    req.user.id,
      description: `Customer ${req.user.uniqueId} changed their password`,
    });
    return res.json({ success: true, message: 'Password changed successfully' });
  } catch (err) {
    console.error('customer/change-password:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/balance
customerRouter.get('/balance', async (req, res) => {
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
    console.error('customer/balance:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/summary
customerRouter.get('/summary', async (req, res) => {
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
    console.error('customer/summary:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/transactions
customerRouter.get('/transactions', async (req, res) => {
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
    return res.json({ success: true, data: txns });
  } catch (err) {
    console.error('customer/transactions:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/transactions/:id
customerRouter.get('/transactions/:id', async (req, res) => {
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
    console.error('customer/transactions/:id:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/payments
customerRouter.get('/payments', async (req, res) => {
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
    console.error('customer/payments:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/receipt
customerRouter.get('/receipt', async (req, res) => {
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
    console.error('customer/receipt:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/customer/notifications
customerRouter.get('/notifications', async (req, res) => {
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
    console.error('customer/notifications:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/customer/notifications/read-all  ← MUST be before /:id/read
customerRouter.put('/notifications/read-all', async (req, res) => {
  try {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE recipient_id = ?', [req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    console.error('customer/notifications/read-all:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/customer/notifications/:id/read
customerRouter.put('/notifications/:id/read', async (req, res) => {
  try {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE id = ? AND recipient_id = ?',
      [req.params.id, req.user.id]
    );
    return res.json({ success: true });
  } catch (err) {
    console.error('customer/notifications/:id/read:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// OWNER ROUTES  —  /api/owner
// ============================================================
const ownerRouter = express.Router();
ownerRouter.use(verifyToken, isOwner);

// ─────────────────────────────────────────────────────────────
// DASHBOARD  (Screen 07)
// GET /api/owner/dashboard
// ─────────────────────────────────────────────────────────────
ownerRouter.get('/dashboard', async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];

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

    return res.json({
      success: true,
      data: {
        todaySales:       sales.totalSales,
        cashCollected:    sales.cashSales,
        creditGiven:      sales.creditSales,
        paymentsReceived: payments.received,
        outstandingDues:  dues.totalDues,
        commissionEarned: commission.earned,
        overdueCustomers: overdue.cnt,
        recentActivity,
      },
    });
  } catch (err) {
    console.error('dashboard:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────
// MANAGERS  (Screens 08, 09, 10)
// ─────────────────────────────────────────────────────────────

// GET /api/owner/managers
ownerRouter.get('/managers', async (req, res) => {
  try {
    const [managers] = await db.query(
      `SELECT u.*,
         (SELECT COUNT(*) FROM users e WHERE e.manager_id=u.id AND e.role='employee') AS employeeCount,
         (SELECT COALESCE(SUM(t.total_amount),0) FROM transactions t
          WHERE t.recorded_by=u.id AND t.is_return=0)                                 AS totalSales,
         (SELECT monthly_amount FROM salaries s WHERE s.user_id=u.id
          ORDER BY s.id DESC LIMIT 1)                                                  AS currentSalary
       FROM users u WHERE u.role='manager' ORDER BY u.created_at DESC`
    );
    return res.json({ success: true, data: managers });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/managers/:id
ownerRouter.get('/managers/:id', async (req, res) => {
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
    const [[txnStats]] = await db.query(
      `SELECT
         COUNT(*) AS total,
         COALESCE(SUM(total_amount),0)                                          AS totalAmount,
         COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END),0) AS cashTotal,
         COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END),0) AS creditTotal
       FROM transactions WHERE recorded_by=? AND is_return=0`, [id]
    );

    return res.json({
      success: true,
      data: { manager, employees, activityLog, salaryHistory, currentSalary, txnStats },
    });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/managers
ownerRouter.post('/managers', async (req, res) => {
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
      recordType: 'user', recordId: managerId,
      newValues: { uniqueId, fullName, phone },
      description: `Manager ${fullName} (${uniqueId}) added`,
    });

    return res.status(201).json({
      success: true, message: 'Manager added',
      data: { id: managerId, uniqueId, fullName, phone },
    });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/managers/:id
ownerRouter.put('/managers/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { fullName, phone, nickname, salary } = req.body;
    const [[old]] = await db.query(
      `SELECT * FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!old)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    await db.query(
      `UPDATE users SET full_name=?,phone=?,nickname=? WHERE id=?`,
      [fullName || old.full_name, phone || old.phone, nickname ?? old.nickname, id]
    );
    if (salary)
      await db.query(
        `INSERT INTO salaries (user_id,monthly_amount,effective_from,set_by) VALUES (?,?,CURDATE(),?)`,
        [id, salary, req.user.id]
      );

    await logActivity({
      performedBy: req.user.id, actionType: 'manager_edited',
      recordType: 'user', recordId: id,
      oldValues: { fullName: old.full_name, phone: old.phone },
      newValues: { fullName, phone, nickname, salary },
      description: `Manager ${old.full_name} updated`,
    });
    await notifyOwner({
      type: 'owner_alert',
      title: `Manager ${old.full_name} record edited`,
      body: `Owner edited manager: ${old.full_name}`,
      relatedRecordType: 'user', relatedRecordId: id,
    });

    return res.json({ success: true, message: 'Manager updated' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// DELETE /api/owner/managers/:id
ownerRouter.delete('/managers/:id', async (req, res) => {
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
      recordType: 'user', recordId: id,
      description: `Manager ${manager.full_name} removed. Records retained.`,
    });
    return res.json({ success: true, message: 'Manager deactivated. Records retained.' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PATCH /api/owner/managers/:id/toggle-active
ownerRouter.patch('/managers/:id/toggle-active', async (req, res) => {
  try {
    const { id } = req.params;
    const [[manager]] = await db.query(
      `SELECT id, full_name, is_active FROM users WHERE id=? AND role='manager'`, [id]
    );
    if (!manager)
      return res.status(404).json({ success: false, message: 'Manager not found' });

    const newStatus = manager.is_active ? 0 : 1;
    await db.query(`UPDATE users SET is_active=? WHERE id=?`, [newStatus, id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'manager_edited',
      recordType: 'users', recordId: id,
      oldValues: { is_active: manager.is_active },
      newValues: { is_active: newStatus },
      description: `Manager ${manager.full_name} ${newStatus ? 'activated' : 'deactivated'}`,
    });
    return res.json({
      success: true,
      message: `Manager ${newStatus ? 'activated' : 'deactivated'}`,
      is_active: newStatus,
    });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// EMPLOYEES  (Screens 11, 12)
// ─────────────────────────────────────────────────────────────

// GET /api/owner/employees
ownerRouter.get('/employees', async (req, res) => {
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
    return res.json({ success: true, data: employees });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/employees/:id
ownerRouter.get('/employees/:id', async (req, res) => {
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
    return res.json({ success: true, data: { employee, salaryHistory, currentSalary } });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// CUSTOMERS  (Screens 13, 14)
// NOTE: /customers/search MUST come before /customers/:id
// ─────────────────────────────────────────────────────────────

// GET /api/owner/customers/search
ownerRouter.get('/customers/search', async (req, res) => {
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
    return res.json({ success: true, data: customers });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/customers
ownerRouter.get('/customers', async (req, res) => {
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
    return res.json({
      success: true,
      data: customers.map(c => ({
        ...c,
        isOverdue:          Boolean(c.isOverdue),
        outstandingBalance: parseFloat(c.outstandingBalance || 0),
      })),
    });
  } catch (err) {
    console.error('getCustomers:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/owner/customers/:id
ownerRouter.get('/customers/:id', async (req, res) => {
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
         (SELECT COUNT(*) FROM transactions t
          WHERE t.customer_id=u.id AND t.is_return=0)                                 AS totalPurchases,
         (SELECT COALESCE(SUM(t.total_amount),0) FROM transactions t
          WHERE t.customer_id=u.id AND t.is_return=0)                                 AS totalBought,
         (SELECT COALESCE(SUM(p.amount),0) FROM payments p
          WHERE p.customer_id=u.id)                                                    AS totalPaid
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
         GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg')
           SEPARATOR ', ') AS itemsSummary
       FROM transactions t
       JOIN users u ON u.id=t.recorded_by
       LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
       WHERE t.customer_id=? AND t.is_return=1
       GROUP BY t.id ORDER BY t.created_at DESC LIMIT 20`, [id]
    );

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
    console.error('getCustomerDetail:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/owner/customers/:id
ownerRouter.put('/customers/:id', async (req, res) => {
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
      `UPDATE users SET ${setClauses} WHERE id=?`,
      [...Object.values(fields), id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'customer_edited',
      recordType: 'users', recordId: id,
      oldValues: old, newValues: fields,
      description: `Owner edited customer #${id}`,
    });
    return res.json({ success: true, message: 'Customer updated successfully' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PATCH /api/owner/customers/:id/toggle-active
ownerRouter.patch('/customers/:id/toggle-active', async (req, res) => {
  try {
    const { id } = req.params;
    const [[user]] = await db.query(
      `SELECT id, full_name, is_active FROM users
       WHERE id=? AND role IN ('customer','customer_vendor')`, [id]
    );
    if (!user)
      return res.status(404).json({ success: false, message: 'Customer not found' });

    const newStatus = user.is_active ? 0 : 1;
    await db.query(`UPDATE users SET is_active=? WHERE id=?`, [newStatus, id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'customer_edited',
      recordType: 'users', recordId: id,
      oldValues: { is_active: user.is_active },
      newValues: { is_active: newStatus },
      description: `Customer ${user.full_name} ${newStatus ? 'activated' : 'deactivated'}`,
    });
    return res.json({
      success: true,
      message: `Customer ${newStatus ? 'activated' : 'deactivated'}`,
      is_active: newStatus,
    });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/customers/:id/payment
ownerRouter.post('/customers/:id/payment', async (req, res) => {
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
    return res.json({
      success: true, message: 'Payment recorded successfully',
      data: { balance_before: balanceBefore, balance_after: balanceAfter, amount_applied: payAmount },
    });
  } catch (err) {
    await conn.rollback();
    console.error('recordPayment:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  } finally { conn.release(); }
});

// GET /api/owner/customers/:id/receipt
ownerRouter.get('/customers/:id/receipt', async (req, res) => {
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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/customers/:id/payments
ownerRouter.get('/customers/:id/payments', async (req, res) => {
  try {
    const { id } = req.params;
    const [payments] = await db.query(
      `SELECT p.*, u.full_name AS receivedByName
       FROM payments p JOIN users u ON u.id=p.received_by
       WHERE p.customer_id=? ORDER BY p.paid_at DESC`, [id]
    );
    const [[bal]] = await db.query(
      `SELECT COALESCE(SUM(balance_due),0) AS total
       FROM transactions WHERE customer_id=? AND status IN ('unpaid','partial') AND is_return=0`, [id]
    );
    return res.json({ success: true, data: payments, outstandingBalance: parseFloat(bal.total) });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/customers/:id/transactions
ownerRouter.get('/customers/:id/transactions', async (req, res) => {
  try {
    const { id } = req.params;
    const { type, status, from, to } = req.query;
    let q = `
      SELECT t.*, u.full_name AS recordedByName,
        GROUP_CONCAT(CONCAT(ti.vegetable_name,' ',ti.quantity_kg,'kg @ Rs',ti.price_per_kg)
          SEPARATOR ' | ') AS itemsSummary
      FROM transactions t
      JOIN users u ON u.id=t.recorded_by
      LEFT JOIN transaction_items ti ON ti.transaction_id=t.id
      WHERE t.customer_id=?`;
    const params = [id];

    if (type)   { q += ' AND t.type=?';              params.push(type); }
    if (status) { q += ' AND t.status=?';            params.push(status); }
    if (from)   { q += ' AND DATE(t.created_at)>=?'; params.push(from); }
    if (to)     { q += ' AND DATE(t.created_at)<=?'; params.push(to); }
    q += ' GROUP BY t.id ORDER BY t.created_at DESC';

    const [txns] = await db.query(q, params);
    return res.json({ success: true, data: txns });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/customers/:id/stats
ownerRouter.get('/customers/:id/stats', async (req, res) => {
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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// OFF-APP CUSTOMERS  (Screens 15, 16)
// ─────────────────────────────────────────────────────────────

// GET /api/owner/offapp
ownerRouter.get('/offapp', async (req, res) => {
  try {
    const [customers] = await db.query(
      `SELECT o.*, u.full_name AS recordedByName
       FROM off_app_customers o
       JOIN users u ON u.id=o.recorded_by
       ORDER BY o.balance_due DESC, o.created_at DESC`
    );
    return res.json({ success: true, data: customers });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/offapp/:id
ownerRouter.get('/offapp/:id', async (req, res) => {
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
    return res.json({ success: true, data: { customer, transactions, payments } });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/offapp
ownerRouter.post('/offapp', async (req, res) => {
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
      description: `Off-app customer ${fullName} added`,
    });
    return res.status(201).json({ success: true, message: 'Off-app customer added', id: result.insertId });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/offapp/:id
ownerRouter.put('/offapp/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { fullName, phone, nickname, areaReference, dueDate, notes, status } = req.body;
    const [[old]] = await db.query('SELECT * FROM off_app_customers WHERE id=?', [id]);
    if (!old)
      return res.status(404).json({ success: false, message: 'Not found' });

    await db.query(
      `UPDATE off_app_customers
       SET full_name=?,phone=?,nickname=?,area_reference=?,due_date=?,notes=?,status=?,last_updated_by=?
       WHERE id=?`,
      [fullName || old.full_name, phone ?? old.phone, nickname ?? old.nickname,
       areaReference ?? old.area_reference, dueDate ?? old.due_date,
       notes ?? old.notes, status || old.status, req.user.id, id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'off_app_customer_updated',
      recordType: 'off_app_customers', recordId: id,
      description: `Off-app customer ${old.full_name} updated`,
    });
    return res.json({ success: true, message: 'Updated successfully' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/offapp/:id/payment
ownerRouter.post('/offapp/:id/payment', async (req, res) => {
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
      `UPDATE off_app_customers SET total_paid=total_paid+?,balance_due=?,status=? WHERE id=?`,
      [payAmt, balAfter, balAfter <= 0 ? 'settled' : 'active', id]
    );
    await conn.query(
      `INSERT INTO payments (off_app_customer_id,amount,balance_before,balance_after,received_by,notes)
       VALUES (?,?,?,?,?,?)`,
      [id, payAmt, balBefore, balAfter, req.user.id, notes || null]
    );

    await conn.commit();
    return res.json({
      success: true, message: 'Payment recorded',
      data: { balance_before: balBefore, balance_after: balAfter },
    });
  } catch (err) {
    await conn.rollback();
    return res.status(500).json({ success: false, message: 'Server error' });
  } finally { conn.release(); }
});

// ─────────────────────────────────────────────────────────────
// ALL SALES  (Screen 17)
// GET /api/owner/sales
// ─────────────────────────────────────────────────────────────
ownerRouter.get('/sales', async (req, res) => {
  try {
    const { from, to, type, managerId, search, isReturn } = req.query;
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
    if (managerId)              { q += ' AND t.recorded_by=?';           params.push(managerId); }
    if (search)                 { q += ' AND (u.full_name LIKE ? OR t.txn_ref LIKE ?)'; params.push(`%${search}%`, `%${search}%`); }
    q += ' GROUP BY t.id ORDER BY t.created_at DESC';

    const [sales] = await db.query(q, params);
    return res.json({ success: true, data: sales });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// VENDORS  (Screens 18, 19)
// ─────────────────────────────────────────────────────────────

// GET /api/owner/vendors
ownerRouter.get('/vendors', async (req, res) => {
  try {
    const [vendors] = await db.query(
      `SELECT u.*,
         COALESCE(SUM(vs.quantity_kg),0)  AS totalBrought,
         COALESCE(SUM(vs.sold_kg),0)      AS totalSold,
         COALESCE(SUM(vs.remaining_kg),0) AS totalRemaining,
         COALESCE((SELECT SUM(vp.commission_amt) FROM vendor_payouts vp WHERE vp.vendor_id=u.id),0) AS totalCommission,
         COALESCE((SELECT SUM(vp.amount_paid)    FROM vendor_payouts vp WHERE vp.vendor_id=u.id),0) AS totalPayout
       FROM users u
       LEFT JOIN vendor_stock vs ON vs.vendor_id=u.id
       WHERE u.role IN ('vendor','customer_vendor')
       GROUP BY u.id ORDER BY u.created_at DESC`
    );
    return res.json({ success: true, data: vendors });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/vendors/:id
ownerRouter.get('/vendors/:id', async (req, res) => {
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
    return res.json({
      success: true,
      data: { vendor, stockHistory, payoutHistory, summary, financials },
    });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// DAILY REPORT  (Screen 20)
// GET /api/owner/reports/daily
// ─────────────────────────────────────────────────────────────
ownerRouter.get('/reports/daily', async (req, res) => {
  try {
    const date = req.query.date || new Date().toISOString().split('T')[0];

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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// ACTIVITY LOG  (Screen 21)
// GET /api/owner/activity
// ─────────────────────────────────────────────────────────────
ownerRouter.get('/activity', async (req, res) => {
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
    return res.json({ success: true, data: logs });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// COMMISSION  (Screen 22)
// ─────────────────────────────────────────────────────────────

// GET /api/owner/commission
ownerRouter.get('/commission', async (req, res) => {
  try {
    const [[settings]] = await db.query('SELECT * FROM shop_settings LIMIT 1');
    const [history]    = await db.query(
      `SELECT ch.*, u.full_name AS changedByName
       FROM commission_history ch JOIN users u ON u.id=ch.changed_by
       ORDER BY ch.changed_at DESC`
    );
    return res.json({ success: true, data: { currentRate: settings.commission_rate, history } });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/commission
ownerRouter.put('/commission', async (req, res) => {
  try {
    const { newRate } = req.body;
    if (!newRate || isNaN(newRate))
      return res.status(400).json({ success: false, message: 'Invalid rate' });

    const [[settings]] = await db.query('SELECT commission_rate FROM shop_settings LIMIT 1');
    const oldRate      = settings.commission_rate;

    await db.query(
      'UPDATE shop_settings SET commission_rate=?,updated_by=? WHERE id=1',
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
    return res.json({ success: true, message: `Commission updated to ${newRate}%` });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// SETTINGS  (Screen 23)
// CRITICAL ORDER: /settings/password MUST be registered BEFORE /settings
// so Express does not match "password" as an :id param
// ─────────────────────────────────────────────────────────────

// PUT /api/owner/settings/password
ownerRouter.put('/settings/password', async (req, res) => {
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
    return res.json({ success: true, message: 'Password changed successfully' });
  } catch (err) {
    console.error('settings/password:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// GET /api/owner/settings
ownerRouter.get('/settings', async (req, res) => {
  try {
    const [[settings]] = await db.query('SELECT * FROM shop_settings WHERE id = 1');
    const [[owner]] = await db.query(
  `SELECT full_name, phone, unique_id FROM users WHERE id = ?`,
  [req.user.id]
);
    return res.json({ success: true, data: { settings: settings || {}, owner: owner || {} } });
  } catch (err) {
    console.error('settings GET:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PUT /api/owner/settings
ownerRouter.put('/settings', async (req, res) => {
  try {
    const { shopName, address, phone, langPref } = req.body;
    await db.query(
      `UPDATE shop_settings SET shop_name=?,address=?,phone=?,updated_by=? WHERE id=1`,
      [shopName, address, phone, req.user.id]
    );
    if (langPref)
  await db.query('UPDATE users SET lang_pref=? WHERE id=?', [langPref, req.user.id]);
    await logActivity({
      performedBy: req.user.id, actionType: 'settings_updated',
      recordType: 'shop_settings', recordId: 1,
      description: 'Shop settings updated',
    });
    return res.json({ success: true, message: 'Settings updated' });
  } catch (err) {
    console.error('settings PUT:', err);
    return res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────
// NOTIFICATIONS  (Screen 24)
// CRITICAL ORDER: /notifications/read-all MUST be before /notifications/:id/read
// ─────────────────────────────────────────────────────────────

// GET /api/owner/notifications
ownerRouter.get('/notifications', async (req, res) => {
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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/notifications/read-all  ← MUST be before /:id/read
ownerRouter.put('/notifications/read-all', async (req, res) => {
  try {
    await db.query(
      'UPDATE notifications SET is_read=1 WHERE recipient_id=?', [req.user.id]
    );
    return res.json({ success: true });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/notifications/:id/read
ownerRouter.put('/notifications/:id/read', async (req, res) => {
  try {
    await db.query(
      'UPDATE notifications SET is_read=1 WHERE id=? AND recipient_id=?',
      [req.params.id, req.user.id]
    );
    return res.json({ success: true });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// SALARY
// ─────────────────────────────────────────────────────────────

// GET /api/owner/salary/:userId
ownerRouter.get('/salary/:userId', async (req, res) => {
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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/salary
ownerRouter.post('/salary', async (req, res) => {
  try {
    const { userId, amount } = req.body;
    await db.query(
      `INSERT INTO salaries (user_id,monthly_amount,effective_from,set_by) VALUES (?,?,CURDATE(),?)`,
      [userId, amount, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'salary_set',
      recordType: 'user', recordId: userId,
      description: `Salary set to Rs ${amount}`,
    });
    return res.json({ success: true, message: 'Salary updated' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/salary/pay
ownerRouter.post('/salary/pay', async (req, res) => {
  try {
    const { userId, amount, type, notes } = req.body;
    await db.query(
      `INSERT INTO salary_payments (user_id,amount,type,notes,paid_by) VALUES (?,?,?,?,?)`,
      [userId, amount, type || 'salary', notes || null, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'salary_paid',
      recordType: 'user', recordId: userId,
      description: `${type || 'Salary'} Rs ${amount} paid`,
    });
    await sendNotification({
      recipientId: userId,
      type: 'salary_credited',
      title: 'Salary Credited', titleUrdu: 'تنخواہ جمع',
      body: `Rs ${amount} has been credited to your account`,
      bodyUrdu: `Rs ${amount} آپ کے اکاؤنٹ میں جمع ہو گئی`,
    });
    return res.json({ success: true, message: 'Payment recorded' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// ─────────────────────────────────────────────────────────────
// VEGETABLES
// ─────────────────────────────────────────────────────────────

// GET /api/owner/vegetables
ownerRouter.get('/vegetables', async (req, res) => {
  try {
    const [veg] = await db.query('SELECT * FROM vegetables WHERE is_active=1 ORDER BY name');
    return res.json({ success: true, data: veg });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// POST /api/owner/vegetables
ownerRouter.post('/vegetables', async (req, res) => {
  try {
    const { name, nameUrdu, price } = req.body;
    const [result] = await db.query(
      `INSERT INTO vegetables (name,name_urdu,current_price,created_by) VALUES (?,?,?,?)`,
      [name, nameUrdu || null, price, req.user.id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'price_changed',
      recordType: 'vegetables', recordId: result.insertId,
      description: `Vegetable "${name}" added at Rs ${price}/kg`,
    });
    return res.status(201).json({ success: true, message: 'Vegetable added', id: result.insertId });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// PUT /api/owner/vegetables/:id
ownerRouter.put('/vegetables/:id', async (req, res) => {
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
      'UPDATE vegetables SET name=?,name_urdu=?,current_price=? WHERE id=?',
      [name || old.name, nameUrdu ?? old.name_urdu, price || old.current_price, id]
    );
    await logActivity({
      performedBy: req.user.id, actionType: 'price_changed',
      recordType: 'vegetables', recordId: id,
      oldValues: { price: old.current_price }, newValues: { price },
      description: `${old.name} price changed from Rs ${old.current_price} to Rs ${price}`,
    });
    return res.json({ success: true, message: 'Updated' });
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});

// GET /api/owner/vegetables/:id/history
ownerRouter.get('/vegetables/:id/history', async (req, res) => {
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
  } catch (err) { return res.status(500).json({ success: false, message: 'Server error' }); }
});



// ============================================================
// SABZIDUKAN — MANAGER API ENDPOINTS
// Paste these routes into server.js AFTER the owner routes
// All routes protected by: verifyToken, isManager
// ============================================================

// ── Middleware helpers (already in your server.js) ──────────
// verifyToken  →  verifies JWT, sets req.user
// requireRole([...]) →  checks req.user.role
// logActivity(...)   →  writes to activity_log table
// ============================================================
// SCREEN 25 — MANAGER DASHBOARD
// GET /api/manager/dashboard
// ============================================================
app.get('/api/manager/dashboard', verifyToken, isManager, async (req, res) => {
  const managerId = req.user.id;
  const today = new Date().toISOString().split('T')[0];

  try {
    // Today's transactions total count & amounts
    const [txnStats] = await db.query(`
      SELECT
        COUNT(*) AS totalTxns,
        COALESCE(SUM(CASE WHEN type='cash'   THEN total_amount ELSE 0 END), 0) AS cashCollected,
        COALESCE(SUM(CASE WHEN type='credit' THEN total_amount ELSE 0 END), 0) AS creditGiven
      FROM transactions
      WHERE recorded_by = ? AND DATE(created_at) = ? AND is_return = 0
    `, [managerId, today]);

    // Payments received today
    const [pymtStats] = await db.query(`
      SELECT COALESCE(SUM(amount), 0) AS paymentsReceived
      FROM payments
      WHERE received_by = ? AND DATE(paid_at) = ?
    `, [managerId, today]);

    // Vendor payouts today
    const [vpStats] = await db.query(`
      SELECT COALESCE(SUM(amount_paid), 0) AS vendorPayouts
      FROM vendor_payouts
      WHERE paid_by = ? AND DATE(paid_at) = ?
    `, [managerId, today]);

    // Overdue customers (credit, unpaid, past due date)
    const [overdueRows] = await db.query(`
      SELECT COUNT(DISTINCT customer_id) AS overdueCustomers
      FROM transactions
      WHERE type='credit' AND status != 'paid'
        AND due_date IS NOT NULL AND due_date < CURDATE()
    `);

    res.json({
      success: true,
      data: {
        totalTxns:        txnStats[0].totalTxns,
        cashCollected:    txnStats[0].cashCollected,
        creditGiven:      txnStats[0].creditGiven,
        paymentsReceived: pymtStats[0].paymentsReceived,
        vendorPayouts:    vpStats[0].vendorPayouts,
        overdueCustomers: overdueRows[0].overdueCustomers,
      }
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// VEGETABLES — used in Selling Screen (Screen 26)
// GET /api/manager/vegetables
// ============================================================
app.get('/api/manager/vegetables', verifyToken, isManager, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT id, name, name_urdu, current_price, unit
      FROM vegetables WHERE is_active = 1 ORDER BY name
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 26 — SUBMIT TRANSACTION (Selling Screen)
// POST /api/manager/transactions
// Body: { customerId?, items:[{vegetableId,qty,pricePerKg}], type, dueDate? }
// ============================================================
app.post('/api/manager/transactions', verifyToken, isManager, async (req, res) => {
  const { customerId, items, type, dueDate } = req.body;
  const managerId = req.user.id;

  if (!items || !items.length || !type) {
    return res.status(400).json({ success: false, message: 'Items and payment type required' });
  }

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Get current commission rate
    const [[settings]] = await conn.query(`SELECT commission_rate FROM shop_settings WHERE id = 1`);
    const commissionRate = parseFloat(settings?.commission_rate || 0);

    // Calculate totals
    let totalAmount = 0;
    const enrichedItems = [];

    for (const item of items) {
      const [[veg]] = await conn.query(`SELECT id, name, current_price FROM vegetables WHERE id = ?`, [item.vegetableId]);
      if (!veg) throw new Error(`Vegetable ${item.vegetableId} not found`);

      const pricePerKg = parseFloat(item.pricePerKg) || parseFloat(veg.current_price);
      const qty        = parseFloat(item.qty);
      const lineTotal  = parseFloat((qty * pricePerKg).toFixed(2));
      totalAmount     += lineTotal;

      // Check if this vegetable has vendor stock
      const [[vendorStock]] = await conn.query(`
        SELECT vs.id, vs.vendor_id, u.full_name AS vendor_name, vs.remaining_kg
        FROM vendor_stock vs
        JOIN users u ON u.id = vs.vendor_id
        WHERE vs.vegetable_id = ? AND vs.status = 'active' AND vs.remaining_kg >= ?
        ORDER BY vs.intake_date ASC LIMIT 1
      `, [item.vegetableId, qty]);

      let commissionAmt = 0, vendorNet = 0, vendorId = null, vendorName = null;
      if (vendorStock) {
        vendorId      = vendorStock.vendor_id;
        vendorName    = vendorStock.vendor_name;
        commissionAmt = parseFloat((lineTotal * commissionRate / 100).toFixed(2));
        vendorNet     = parseFloat((lineTotal - commissionAmt).toFixed(2));
        // Deduct from vendor stock
        await conn.query(`UPDATE vendor_stock SET sold_kg = sold_kg + ? WHERE id = ?`, [qty, vendorStock.id]);
      }

      enrichedItems.push({
        vegetableId: veg.id, vegetableName: veg.name,
        qty, pricePerKg, lineTotal,
        vendorId, vendorName, commissionRate, commissionAmt, vendorNet,
      });
    }

    // Insert transaction
    const txnRef = generateTxnRef();
    const status  = type === 'cash' ? 'paid' : 'unpaid';
    const amtPaid = type === 'cash' ? totalAmount : 0;
    const balDue  = type === 'cash' ? 0 : totalAmount;

    const [txnResult] = await conn.query(`
      INSERT INTO transactions
        (txn_ref, customer_id, type, total_amount, amount_paid, balance_due, status, due_date, recorded_by)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [txnRef, customerId || null, type, totalAmount, amtPaid, balDue, status, dueDate || null, managerId]);

    const txnId = txnResult.insertId;

    // Insert items
    for (const item of enrichedItems) {
      await conn.query(`
        INSERT INTO transaction_items
          (transaction_id, vegetable_id, vegetable_name, quantity_kg, price_per_kg, line_total,
           vendor_id, vendor_name, commission_rate, commission_amt, vendor_net)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [txnId, item.vegetableId, item.vegetableName, item.qty, item.pricePerKg, item.lineTotal,
          item.vendorId, item.vendorName, item.commissionRate, item.commissionAmt, item.vendorNet]);
    }

    // Update customer outstanding balance if credit
    if (customerId && type === 'credit') {
      await conn.query(`UPDATE users SET updated_at = NOW() WHERE id = ?`, [customerId]);
    }

    // If credit + due date → notify customer and manager
    if (customerId && type === 'credit' && dueDate) {
      await conn.query(`
        INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu, related_record_type, related_record_id)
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

    // Activity log
    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, new_values, description)
      VALUES (?, 'sale_recorded', 'transaction', ?, ?, ?)
    `, [managerId, txnId, JSON.stringify({ txnRef, type, totalAmount }), `Sale ${txnRef} recorded`]);

    await conn.commit();
    res.json({ success: true, data: { id: txnId, txnRef } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// TRANSACTION RECEIPT
// GET /api/manager/transactions/:id/receipt
// ============================================================
app.get('/api/manager/transactions/:id/receipt', verifyToken, isManager, async (req, res) => {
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
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// PARKED TRANSACTIONS (Screen 26 — Park/Resume)
// GET  /api/manager/parked
// POST /api/manager/parked
// DELETE /api/manager/parked/:id
// ============================================================
app.get('/api/manager/parked', verifyToken, isManager, async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT * FROM parked_transactions WHERE manager_id = ? ORDER BY parked_at DESC`,
      [req.user.id]
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/parked', verifyToken, isManager, async (req, res) => {
  const { cart_data, customer_id, customer_name, payment_type, due_date } = req.body;
  try {
    const [result] = await db.query(`
      INSERT INTO parked_transactions (manager_id, customer_id, customer_name, cart_data, payment_type, due_date)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [req.user.id, customer_id || null, customer_name || null, JSON.stringify(cart_data), payment_type || 'cash', due_date || null]);
    res.json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.delete('/api/manager/parked/:id', verifyToken, isManager, async (req, res) => {
  try {
    await db.query(`DELETE FROM parked_transactions WHERE id = ? AND manager_id = ?`, [req.params.id, req.user.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 27 — CUSTOMER SEARCH
// GET /api/manager/customers/search?q=...
// NOTE: must be registered BEFORE /api/manager/customers/:id
// ============================================================
app.get('/api/manager/customers/search', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
  try {
    const like = `%${q}%`;
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance,
             MAX(t.created_at) AS lastTxnDate,
             (SELECT COUNT(*) FROM transactions t2
              WHERE t2.customer_id = u.id AND t2.type='credit'
                AND t2.status != 'paid' AND t2.due_date < CURDATE()) > 0 AS isOverdue
      FROM users u
      LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE u.role IN ('customer','customer_vendor')
        AND (u.full_name LIKE ? OR u.phone LIKE ? OR u.nickname LIKE ? OR u.unique_id LIKE ?)
      GROUP BY u.id
      ORDER BY u.full_name
      LIMIT 20
    `, [like, like, like, like]);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 30 — MANAGER CUSTOMER LIST
// GET /api/manager/customers?search=&filter=
// ============================================================
app.get('/api/manager/customers', verifyToken, isManager, async (req, res) => {
  const { search, filter } = req.query;
  try {
    let where = `u.role IN ('customer','customer_vendor')`;
    const params = [];
    if (search) {
      where += ` AND (u.full_name LIKE ? OR u.phone LIKE ? OR u.nickname LIKE ? OR u.unique_id LIKE ?)`;
      const like = `%${search}%`;
      params.push(like, like, like, like);
    }
    if (filter === 'Inactive') where += ` AND u.is_active = 0`;

    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance,
             MAX(t.created_at) AS lastTxnDate,
             (SELECT COUNT(*) FROM transactions t2
              WHERE t2.customer_id = u.id AND t2.type='credit'
                AND t2.status != 'paid' AND t2.due_date < CURDATE()) > 0 AS isOverdue
      FROM users u
      LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE ${where}
      GROUP BY u.id
      ORDER BY isOverdue DESC, u.full_name
    `, params);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 31 — MANAGER CUSTOMER DETAIL
// GET /api/manager/customers/:id
// ============================================================
app.get('/api/manager/customers/:id', verifyToken, isManager, async (req, res) => {
  try {
    const [[customer]] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active, u.created_at,
             COALESCE(SUM(CASE WHEN t.status != 'paid' THEN t.balance_due ELSE 0 END), 0) AS outstandingBalance
      FROM users u LEFT JOIN transactions t ON t.customer_id = u.id
      WHERE u.id = ?
      GROUP BY u.id
    `, [req.params.id]);

    if (!customer) return res.status(404).json({ success: false, message: 'Customer not found' });

    // Purchases with item summary
    const [purchases] = await db.query(`
      SELECT t.*,
             GROUP_CONCAT(ti.vegetable_name, ' (', ti.quantity_kg, 'kg)' SEPARATOR ', ') AS itemsSummary
      FROM transactions t
      LEFT JOIN transaction_items ti ON ti.transaction_id = t.id
      WHERE t.customer_id = ? AND t.is_return = 0
      GROUP BY t.id
      ORDER BY t.created_at DESC
    `, [req.params.id]);

    // Payments
    const [payments] = await db.query(`
      SELECT p.*, u.full_name AS receivedByName
      FROM payments p JOIN users u ON u.id = p.received_by
      WHERE p.customer_id = ?
      ORDER BY p.paid_at DESC
    `, [req.params.id]);

    res.json({ success: true, data: { customer, purchases, payments } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 32 — RECORD PAYMENT
// POST /api/manager/customers/:id/payment
// Body: { amount, notes? }
// ============================================================
app.post('/api/manager/customers/:id/payment', verifyToken, isManager, async (req, res) => {
  const { amount, notes } = req.body;
  const customerId = parseInt(req.params.id);
  const managerId  = req.user.id;

  if (!amount || amount <= 0) return res.status(400).json({ success: false, message: 'Valid amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Get outstanding balance
    const [[balRow]] = await conn.query(`
      SELECT COALESCE(SUM(balance_due), 0) AS outstanding
      FROM transactions
      WHERE customer_id = ? AND status != 'paid' AND is_return = 0
    `, [customerId]);

    const balanceBefore = parseFloat(balRow.outstanding);
    const balanceAfter  = Math.max(0, parseFloat((balanceBefore - amount).toFixed(2)));

    // Record payment
    await conn.query(`
      INSERT INTO payments (customer_id, amount, balance_before, balance_after, received_by, notes)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [customerId, amount, balanceBefore, balanceAfter, managerId, notes || null]);

    // Update transaction balance_due (oldest first)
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
          UPDATE transactions SET balance_due=balance_due-?, amount_paid=amount_paid+?,
            status=CASE WHEN amount_paid+? >= total_amount THEN 'paid' ELSE 'partial' END
          WHERE id=?
        `, [remaining, remaining, remaining, txn.id]);
        remaining = 0;
      }
    }

    // Notify customer
    await conn.query(`
      INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu)
      VALUES (?, 'payment_received', 'Payment Received', 'ادائیگی موصول', ?, ?)
    `, [customerId,
        `Rs.${amount} received. Remaining balance: Rs.${balanceAfter}`,
        `${amount} روپے موصول ہوئے۔ بقایا: ${balanceAfter} روپے`]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'payment_received', 'payment', ?, ?)
    `, [managerId, customerId, `Payment Rs.${amount} from customer ${customerId}`]);

    await conn.commit();
    res.json({ success: true, data: { balanceBefore, balanceAfter, amountPaid: amount } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 33 — CUSTOMER DUES RECEIPT
// GET /api/manager/customers/:id/receipt
// ============================================================
app.get('/api/manager/customers/:id/receipt', verifyToken, isManager, async (req, res) => {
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
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 34 — ADD REGISTERED CUSTOMER
// POST /api/manager/customers
// Body: { fullName, phone, nickname?, referenceNote? }
// ============================================================
app.post('/api/manager/customers', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, nickname, referenceNote } = req.body;
  const managerId = req.user.id;

  if (!fullName || !phone) return res.status(400).json({ success: false, message: 'Name and phone required' });

  try {
    const [[existing]] = await db.query(`SELECT id FROM users WHERE phone=?`, [phone]);
    if (existing) return res.status(409).json({ success: false, message: 'Phone already registered' });

    const uniqueId = await generateUniqueId('customer');
    // Default password = last 4 digits of phone
    const bcrypt = require('bcryptjs');
    const hashedPass = await bcrypt.hash(phone.slice(-4), 10);

    const [result] = await db.query(`
      INSERT INTO users (unique_id, full_name, phone, nickname, password, role, added_by)
      VALUES (?, ?, ?, ?, ?, 'customer', ?)
    `, [uniqueId, fullName, phone, nickname || null, hashedPass, managerId]);

    await db.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'customer_added', 'user', ?, ?)
    `, [managerId, result.insertId, `Customer ${fullName} added`]);

    res.json({ success: true, data: { id: result.insertId, uniqueId } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 35 — ADD OFF-APP CUSTOMER
// POST /api/manager/off-app-customers
// Body: { fullName, phone?, nickname?, areaReference?, items[], totalAmount, dueDate?, notes? }
// ============================================================
app.post('/api/manager/off-app-customers', verifyToken, isManager, async (req, res) => {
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

    // Record a transaction for the off-app customer
    if (items && items.length > 0) {
      const txnRef = generateTxnRef();
      await conn.query(`
        INSERT INTO transactions
          (txn_ref, off_app_customer_id, type, total_amount, balance_due, status, due_date, recorded_by)
        VALUES (?, ?, 'credit', ?, ?, 'unpaid', ?, ?)
      `, [txnRef, offAppId, totalAmount||0, totalAmount||0, dueDate||null, managerId]);

      const txnId = (await conn.query(`SELECT LAST_INSERT_ID() AS id`))[0][0].id;
      for (const item of items) {
        if (!item.vegetableId) continue;
        const [[veg]] = await conn.query(`SELECT name, current_price FROM vegetables WHERE id=?`, [item.vegetableId]);
        const qty = parseFloat(item.qty)||0;
        const price = parseFloat(item.pricePerKg)||parseFloat(veg?.current_price||0);
        await conn.query(`
          INSERT INTO transaction_items (transaction_id, vegetable_id, vegetable_name, quantity_kg, price_per_kg, line_total)
          VALUES (?, ?, ?, ?, ?, ?)
        `, [txnId, item.vegetableId, veg?.name||'', qty, price, qty*price]);
      }
    }

    // Create persistent reminder notification for manager
    await conn.query(`
      INSERT INTO notifications
        (recipient_id, type, title, title_urdu, body, body_urdu, related_record_type, related_record_id)
      VALUES (?, 'off_app_reminder', 'Off-App Customer Reminder', 'بغیر ایپ گاہک یاددہانی', ?, ?, 'off_app_customer', ?)
    `, [managerId,
        `Follow up with ${fullName} — Rs.${totalAmount} outstanding`,
        `${fullName} سے رابطہ کریں — ${totalAmount} روپے باقی ہیں`,
        offAppId]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'off_app_customer_added', 'off_app_customer', ?, ?)
    `, [managerId, offAppId, `Off-app customer ${fullName} added`]);

    await conn.commit();
    res.json({ success: true, data: { id: offAppId } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 36 — OFF-APP CUSTOMER DETAIL
// GET /api/manager/off-app-customers/:id
// ============================================================
app.get('/api/manager/off-app-customers/:id', verifyToken, isManager, async (req, res) => {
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
      WHERE p.off_app_customer_id=?
      ORDER BY p.paid_at DESC
    `, [req.params.id]);

    res.json({ success: true, data: { ...customer, purchases, payments } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// SCREEN 36 — ADD PAYMENT TO OFF-APP CUSTOMER
// POST /api/manager/off-app-customers/:id/payment
app.post('/api/manager/off-app-customers/:id/payment', verifyToken, isManager, async (req, res) => {
  const { amount } = req.body;
  const offAppId  = parseInt(req.params.id);
  const managerId = req.user.id;
  if (!amount || amount <= 0) return res.status(400).json({ success: false, message: 'Valid amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [[cust]] = await conn.query(`SELECT balance_due, total_paid FROM off_app_customers WHERE id=?`, [offAppId]);
    const balBefore = parseFloat(cust.balance_due);
    const balAfter  = Math.max(0, parseFloat((balBefore - amount).toFixed(2)));

    await conn.query(`
      INSERT INTO payments (off_app_customer_id, amount, balance_before, balance_after, received_by)
      VALUES (?, ?, ?, ?, ?)
    `, [offAppId, amount, balBefore, balAfter, managerId]);

    const newStatus = balAfter <= 0 ? 'settled' : 'active';
    await conn.query(`
      UPDATE off_app_customers
      SET total_paid=total_paid+?, balance_due=?, status=?, last_updated_by=?
      WHERE id=?
    `, [amount, balAfter, newStatus, managerId, offAppId]);

    await conn.commit();
    res.json({ success: true, data: { balanceBefore: balBefore, balanceAfter: balAfter } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// MARK OFF-APP CUSTOMER SETTLED
// PUT /api/manager/off-app-customers/:id/settle
app.put('/api/manager/off-app-customers/:id/settle', verifyToken, isManager, async (req, res) => {
  try {
    await db.query(
      `UPDATE off_app_customers SET status='settled', balance_due=0, last_updated_by=? WHERE id=?`,
      [req.user.id, req.params.id]
    );
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 37 — LINK OFF-APP TO REGISTERED
// POST /api/manager/off-app-customers/:id/link
// Body: { registeredUserId }
// ============================================================
app.post('/api/manager/off-app-customers/:id/link', verifyToken, isManager, async (req, res) => {
  const { registeredUserId } = req.body;
  const offAppId  = parseInt(req.params.id);
  const managerId = req.user.id;

  if (!registeredUserId) return res.status(400).json({ success: false, message: 'registeredUserId required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Migrate all transactions from off_app_customer to registered user
    await conn.query(`
      UPDATE transactions SET customer_id=?, off_app_customer_id=NULL
      WHERE off_app_customer_id=?
    `, [registeredUserId, offAppId]);

    // Migrate all payments
    await conn.query(`
      UPDATE payments SET customer_id=?, off_app_customer_id=NULL
      WHERE off_app_customer_id=?
    `, [registeredUserId, offAppId]);

    // Get outstanding balance to apply to user's record
    const [[offApp]] = await conn.query(`SELECT balance_due FROM off_app_customers WHERE id=?`, [offAppId]);

    // Mark off-app as linked
    await conn.query(`
      UPDATE off_app_customers SET status='linked', linked_user_id=?, last_updated_by=? WHERE id=?
    `, [registeredUserId, managerId, offAppId]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'off_app_customer_linked', 'off_app_customer', ?, ?)
    `, [managerId, offAppId, `Off-app customer linked to user ${registeredUserId}`]);

    await conn.commit();
    res.json({ success: true, data: { migratedBalance: offApp?.balance_due || 0 } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 38 — RETURN PROCESSING
// GET  /api/manager/transactions/search-return?q=
// GET  /api/manager/transactions/:id/return-detail
// POST /api/manager/returns
// ============================================================

// NOTE: Register search-return BEFORE /:id routes
app.get('/api/manager/transactions/search-return', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
  try {
    const like = `%${q}%`;
    const [rows] = await db.query(`
      SELECT t.id, t.txn_ref, t.total_amount, t.created_at,
             u.full_name AS customerName
      FROM transactions t
      LEFT JOIN users u ON u.id = t.customer_id
      WHERE t.is_return = 0 AND (t.txn_ref LIKE ? OR u.full_name LIKE ?)
      ORDER BY t.created_at DESC LIMIT 20
    `, [like, like]);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.get('/api/manager/transactions/:id/return-detail', verifyToken, isManager, async (req, res) => {
  try {
    const [[txn]] = await db.query(`
      SELECT t.*, u.full_name AS customerName
      FROM transactions t LEFT JOIN users u ON u.id=t.customer_id WHERE t.id=?
    `, [req.params.id]);
    const [items] = await db.query(`SELECT * FROM transaction_items WHERE transaction_id=?`, [req.params.id]);
    res.json({ success: true, data: { ...txn, items } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.post('/api/manager/returns', verifyToken, isManager, async (req, res) => {
  const { txnId, items } = req.body;  // items: [{txnItemId, returnQty}]
  const managerId = req.user.id;
  if (!txnId || !items?.length) return res.status(400).json({ success: false, message: 'txnId and items required' });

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

      // If this was a vendor item, restore stock
      if (ti.vendor_id) {
        await conn.query(`
          UPDATE vendor_stock SET sold_kg = sold_kg - ?
          WHERE vendor_id=? AND vegetable_id=? AND sold_kg >= ?
          ORDER BY intake_date ASC LIMIT 1
        `, [qty, ti.vendor_id, ti.vegetable_id, qty]);
      }
    }

    // Insert return transaction
    const returnRef = generateTxnRef().replace('TXN', 'RTN');
    await conn.query(`
      INSERT INTO transactions
        (txn_ref, customer_id, type, total_amount, amount_paid, balance_due, status, is_return, original_txn_id, recorded_by)
      VALUES (?, ?, 'cash', ?, ?, 0, 'paid', 1, ?, ?)
    `, [returnRef, origTxn.customer_id, refundTotal, refundTotal, txnId, managerId]);

    // If original was credit, reduce balance_due
    if (origTxn.customer_id && origTxn.type === 'credit') {
      await conn.query(`
        UPDATE transactions SET balance_due = GREATEST(0, balance_due - ?),
          status = CASE WHEN GREATEST(0, balance_due - ?) = 0 THEN 'paid'
                        WHEN balance_due - ? < total_amount THEN 'partial'
                        ELSE status END
        WHERE id=?
      `, [refundTotal, refundTotal, refundTotal, txnId]);
    }

    // Notify owner
    const [[owner]] = await conn.query(`SELECT id FROM users WHERE role='owner' LIMIT 1`);
    if (owner) {
      await conn.query(`
        INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu, related_record_type, related_record_id)
        VALUES (?, 'return_processed', 'Return Processed', 'واپسی', ?, ?, 'transaction', ?)
      `, [owner.id,
          `Return processed by manager. Refund: Rs.${refundTotal}`,
          `مینیجر نے واپسی کی۔ واپسی رقم: ${refundTotal} روپے`,
          txnId]);
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'return_processed', 'transaction', ?, ?)
    `, [managerId, txnId, `Return processed. Refund: Rs.${refundTotal}`]);

    await conn.commit();
    res.json({ success: true, data: { refundTotal, returnRef } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 39 — MANAGER VENDOR LIST
// GET /api/manager/vendors
// ============================================================
app.get('/api/manager/vendors', verifyToken, isManager, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.vendor_name, u.phone,
             COALESCE(SUM(vs.quantity_kg), 0)  AS totalBrought,
             COALESCE(SUM(vs.sold_kg), 0)      AS totalSold,
             COALESCE(SUM(vs.remaining_kg), 0) AS totalRemaining,
             COALESCE(SUM(vp.amount_paid), 0)  AS totalPayout
      FROM users u
      LEFT JOIN vendor_stock vs ON vs.vendor_id = u.id
      LEFT JOIN vendor_payouts vp ON vp.vendor_id = u.id
      WHERE u.role IN ('vendor','customer_vendor')
      GROUP BY u.id
      ORDER BY u.full_name
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// VENDOR SEARCH (Screen 40)
// GET /api/manager/vendors/search?q=
// NOTE: must be registered BEFORE /api/manager/vendors/:id
app.get('/api/manager/vendors/search', verifyToken, isManager, async (req, res) => {
  const q = req.query.q || '';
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
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 40 — ADD VENDOR STOCK INTAKE
// POST /api/manager/vendor-stock
// Body: { vendorId, items:[{vegetableId, qtyKg, sellingPricePerKg}] }
// ============================================================
app.post('/api/manager/vendor-stock', verifyToken, isManager, async (req, res) => {
  const { vendorId, items } = req.body;
  const managerId = req.user.id;
  if (!vendorId || !items?.length) return res.status(400).json({ success: false, message: 'vendorId and items required' });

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
    `, [managerId, vendorId, `Stock intake from vendor ${vendorId}`]);

    await conn.commit();
    res.json({ success: true, data: { ids } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 41 — MANAGER VENDOR DETAIL
// GET /api/manager/vendors/:id
// ============================================================
app.get('/api/manager/vendors/:id', verifyToken, isManager, async (req, res) => {
  try {
    const [[vendor]] = await db.query(
      `SELECT id, unique_id, full_name, vendor_name, phone FROM users WHERE id=?`,
      [req.params.id]
    );
    if (!vendor) return res.status(404).json({ success: false, message: 'Vendor not found' });

    const [stockHistory] = await db.query(`
      SELECT vs.*, v.name AS vegetable_name
      FROM vendor_stock vs JOIN vegetables v ON v.id=vs.vegetable_id
      WHERE vs.vendor_id=? ORDER BY vs.intake_date DESC
    `, [req.params.id]);

    const [payoutHistory] = await db.query(`
      SELECT vp.*, u.full_name AS paidByName
      FROM vendor_payouts vp JOIN users u ON u.id=vp.paid_by
      WHERE vp.vendor_id=? ORDER BY vp.paid_at DESC
    `, [req.params.id]);

    // Summary
    const [[summary]] = await db.query(`
      SELECT
        COALESCE(SUM(quantity_kg), 0)  AS totalBrought,
        COALESCE(SUM(sold_kg), 0)      AS totalSold,
        COALESCE(SUM(remaining_kg), 0) AS totalRemaining
      FROM vendor_stock WHERE vendor_id=?
    `, [req.params.id]);

    // Financials — commission is visible here to manager (FR-12 only hides from vendor-facing views)
    // gross = sum of (sold_kg * selling_price) per stock entry via transaction_items
    const [[financials]] = await db.query(`
      SELECT
        COALESCE(SUM(ti.line_total), 0)        AS totalGross,
        COALESCE(SUM(ti.commission_amt), 0)    AS totalCommission,
        COALESCE(SUM(ti.vendor_net), 0)        AS totalNetEarned,
        COALESCE((SELECT SUM(amount_paid) FROM vendor_payouts WHERE vendor_id=?), 0) AS totalPaidOut
      FROM transaction_items ti WHERE ti.vendor_id=?
    `, [req.params.id, req.params.id]);

    res.json({ success: true, data: { vendor, stockHistory, payoutHistory, summary, financials } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 42 — PROCESS VENDOR PAYOUT
// POST /api/manager/vendor-payouts
// Body: { vendorId, amount, notes? }
// ============================================================
app.post('/api/manager/vendor-payouts', verifyToken, isManager, async (req, res) => {
  const { vendorId, amount, notes } = req.body;
  const managerId = req.user.id;
  if (!vendorId || !amount || amount <= 0) return res.status(400).json({ success: false, message: 'vendorId and amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Calculate net owed
    const [[fin]] = await conn.query(`
      SELECT
        COALESCE(SUM(ti.vendor_net), 0) AS totalNetEarned,
        COALESCE((SELECT SUM(amount_paid) FROM vendor_payouts WHERE vendor_id=?), 0) AS totalPaidOut
      FROM transaction_items ti WHERE ti.vendor_id=?
    `, [vendorId, vendorId]);

    const [[commRow]] = await conn.query(`SELECT commission_rate FROM shop_settings WHERE id=1`);
    const commRate = parseFloat(commRow?.commission_rate || 0);

    const netOwed     = parseFloat((fin.totalNetEarned - fin.totalPaidOut).toFixed(2));
    const grossForPay = parseFloat(amount);
    const commAmt     = parseFloat((grossForPay * commRate / 100).toFixed(2));
    const netPay      = parseFloat((grossForPay - commAmt).toFixed(2));
    const balBefore   = netOwed;
    const balAfter    = parseFloat((balBefore - netPay).toFixed(2));

    await conn.query(`
      INSERT INTO vendor_payouts
        (vendor_id, gross_amount, commission_amt, net_amount, amount_paid, balance_before, balance_after, paid_by, notes)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [vendorId, grossForPay, commAmt, netPay, netPay, balBefore, balAfter, managerId, notes||null]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'vendor_payout_given', 'vendor', ?, ?)
    `, [managerId, vendorId, `Payout Rs.${netPay} to vendor ${vendorId}`]);

    // Notify vendor if they are app user
    const [[vendorUser]] = await conn.query(`SELECT id, role FROM users WHERE id=?`, [vendorId]);
    if (vendorUser?.role !== 'vendor' || vendorUser?.role === 'customer_vendor') {
      await conn.query(`
        INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu)
        VALUES (?, 'vendor_payout', 'Payout Received', 'ادائیگی موصول', ?, ?)
      `, [vendorId,
          `Rs.${netPay} payout credited. Remaining: Rs.${Math.max(0, balAfter)}`,
          `${netPay} روپے ادا کیے۔ باقی: ${Math.max(0, balAfter)} روپے`]);
    }

    await conn.commit();
    res.json({ success: true, data: { amountPaid: netPay, balanceBefore: balBefore, balanceAfter: balAfter } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 43 — MY EMPLOYEES
// GET /api/manager/employees
// ============================================================
app.get('/api/manager/employees', verifyToken, isManager, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active, u.created_at,
             s.monthly_amount AS currentSalary
      FROM users u
      LEFT JOIN salaries s ON s.user_id = u.id
        AND s.id = (SELECT id FROM salaries WHERE user_id=u.id ORDER BY created_at DESC LIMIT 1)
      WHERE u.role = 'employee' AND u.manager_id = ?
      ORDER BY u.is_active DESC, u.full_name
    `, [req.user.id]);
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// SCREEN 44 — ADD EMPLOYEE
// POST /api/manager/employees
// Body: { fullName, phone, password?, nickname?, salary? }
// ============================================================
app.post('/api/manager/employees', verifyToken, isManager, async (req, res) => {
  const { fullName, phone, password, nickname, salary } = req.body;
  const managerId = req.user.id;
  if (!fullName || !phone) return res.status(400).json({ success: false, message: 'Name and phone required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [[existing]] = await conn.query(`SELECT id FROM users WHERE phone=?`, [phone]);
    if (existing) throw new Error('Phone already registered');

    const bcrypt = require('bcryptjs');
    const hashedPass = await bcrypt.hash(password || 'sabzi1234', 10);
    const uniqueId = await generateUniqueId('employee');

    const [result] = await conn.query(`
      INSERT INTO users (unique_id, full_name, phone, nickname, password, role, manager_id, added_by)
      VALUES (?, ?, ?, ?, ?, 'employee', ?, ?)
    `, [uniqueId, fullName, phone, nickname||null, hashedPass, managerId, managerId]);

    const empId = result.insertId;

    if (salary && salary > 0) {
      await conn.query(`
        INSERT INTO salaries (user_id, monthly_amount, effective_from, set_by)
        VALUES (?, ?, CURDATE(), ?)
      `, [empId, salary, managerId]);
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'employee_added', 'user', ?, ?)
    `, [managerId, empId, `Employee ${fullName} added`]);

    await conn.commit();
    res.json({ success: true, data: { id: empId, uniqueId } });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// SCREEN 44 — EDIT EMPLOYEE
// PUT /api/manager/employees/:id
app.put('/api/manager/employees/:id', verifyToken, isManager, async (req, res) => {
  const { fullName, nickname, salary } = req.body;
  const managerId = req.user.id;
  const empId = parseInt(req.params.id);

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Verify employee belongs to this manager
    const [[emp]] = await conn.query(`SELECT id FROM users WHERE id=? AND manager_id=? AND role='employee'`, [empId, managerId]);
    if (!emp) throw new Error('Employee not found or not authorized');

    await conn.query(
      `UPDATE users SET full_name=?, nickname=? WHERE id=?`,
      [fullName, nickname||null, empId]
    );

    if (salary && salary > 0) {
      await conn.query(
        `INSERT INTO salaries (user_id, monthly_amount, effective_from, set_by) VALUES (?, ?, CURDATE(), ?)`,
        [empId, salary, managerId]
      );
    }

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'employee_edited', 'user', ?, ?)
    `, [managerId, empId, `Employee ${empId} updated`]);

    await conn.commit();
    res.json({ success: true });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 45 — MANAGER EMPLOYEE DETAIL
// GET /api/manager/employees/:id
// ============================================================
app.get('/api/manager/employees/:id', verifyToken, isManager, async (req, res) => {
  try {
    const [[employee]] = await db.query(`
      SELECT u.id, u.unique_id, u.full_name, u.phone, u.nickname, u.is_active, u.created_at
      FROM users u WHERE u.id=? AND u.manager_id=? AND u.role='employee'
    `, [req.params.id, req.user.id]);
    if (!employee) return res.status(404).json({ success: false, message: 'Employee not found' });

    const [[currentSalary]] = await db.query(`
      SELECT monthly_amount FROM salaries WHERE user_id=? ORDER BY created_at DESC LIMIT 1
    `, [req.params.id]);

    const [salaryHistory] = await db.query(`
      SELECT sp.*, u.full_name AS paidByName
      FROM salary_payments sp JOIN users u ON u.id=sp.paid_by
      WHERE sp.user_id=? ORDER BY sp.paid_at DESC
    `, [req.params.id]);

    res.json({ success: true, data: { employee, currentSalary, salaryHistory } });
  } catch (err) {
    console.error(err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// PAY EMPLOYEE SALARY
// POST /api/manager/employees/:id/salary
// Body: { amount, type: 'salary'|'advance'|'deduction', notes? }
app.post('/api/manager/employees/:id/salary', verifyToken, isManager, async (req, res) => {
  const { amount, type, notes } = req.body;
  const managerId = req.user.id;
  const empId     = parseInt(req.params.id);

  if (!amount || amount <= 0) return res.status(400).json({ success: false, message: 'Valid amount required' });

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    const [[emp]] = await conn.query(`SELECT id, full_name FROM users WHERE id=? AND manager_id=?`, [empId, managerId]);
    if (!emp) throw new Error('Not authorized');

    await conn.query(`
      INSERT INTO salary_payments (user_id, amount, type, notes, paid_by)
      VALUES (?, ?, ?, ?, ?)
    `, [empId, amount, type||'salary', notes||null, managerId]);

    // Notify employee
    await conn.query(`
      INSERT INTO notifications (recipient_id, type, title, title_urdu, body, body_urdu)
      VALUES (?, 'salary_credited', 'Salary Payment', 'تنخواہ', ?, ?)
    `, [empId,
        `${type||'salary'} of Rs.${amount} credited`,
        `${amount} روپے ${type||'salary'} جمع ہو گئے`]);

    await conn.query(`
      INSERT INTO activity_log (performed_by, action_type, record_type, record_id, description)
      VALUES (?, 'salary_paid', 'salary_payment', ?, ?)
    `, [managerId, empId, `${type} Rs.${amount} paid to employee ${empId}`]);

    await conn.commit();
    res.json({ success: true });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ success: false, message: err.message || 'Server error' });
  } finally {
    conn.release();
  }
});

// ============================================================
// SCREEN 46 — MANAGER NOTIFICATIONS
// GET  /api/manager/notifications
// PUT  /api/manager/notifications/:id/read
// PUT  /api/manager/notifications/read-all
// NOTE: read-all must be registered BEFORE /:id/read
// ============================================================
app.get('/api/manager/notifications', verifyToken, isManager, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT * FROM notifications WHERE recipient_id=? ORDER BY created_at DESC LIMIT 100
    `, [req.user.id]);
    const [[countRow]] = await db.query(
      `SELECT COUNT(*) AS cnt FROM notifications WHERE recipient_id=? AND is_read=0`,
      [req.user.id]
    );
    res.json({ success: true, data: rows, unreadCount: countRow.cnt });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/notifications/read-all', verifyToken, isManager, async (req, res) => {
  try {
    await db.query(`UPDATE notifications SET is_read=1 WHERE recipient_id=?`, [req.user.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

app.put('/api/manager/notifications/:id/read', verifyToken, isManager, async (req, res) => {
  try {
    await db.query(`UPDATE notifications SET is_read=1 WHERE id=? AND recipient_id=?`, [req.params.id, req.user.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// ============================================================
// END OF MANAGER ROUTES
// ============================================================


// ============================================================
// MOUNT ROUTERS
// ============================================================
app.use('/api/auth',     authRouter);
app.use('/api/customer', customerRouter);
app.use('/api/owner',    ownerRouter);

// ── Health Check ──────────────────────────────────────────────
app.get('/api/health', (_, res) =>
  res.json({ status: 'ok', time: new Date().toISOString() })
);

// ── 404 Fallback ──────────────────────────────────────────────
app.use((_, res) =>
  res.status(404).json({ success: false, message: 'Route not found' })
);

// ── Start Server ──────────────────────────────────────────────
const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`🚀 SabziDukan running on port ${PORT}`));