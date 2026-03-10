const db = require('../config/db');
const { v4: uuidv4 } = require('uuid');

// Get user by phone number
const getUserByPhone = async (phone) => {
  const [rows] = await db.execute(
    'SELECT * FROM users WHERE phone = ?',
    [phone]
  );
  return rows[0];
};

// Get user by unique ID
const getUserById = async (uniqueId) => {
  const [rows] = await db.execute(
    'SELECT * FROM users WHERE unique_id = ?',
    [uniqueId]
  );
  return rows[0];
};

// Create new user
const createUser = async (userData) => {
  const uniqueId = uuidv4().substring(0, 8).toUpperCase();
  const {
    fullName,
    phone,
    nickname,
    password,
    role,
    vendorName,
  } = userData;

  const [result] = await db.execute(
    `INSERT INTO users 
    (unique_id, full_name, phone, nickname, password, role, vendor_name, is_active, created_at) 
    VALUES (?, ?, ?, ?, ?, ?, ?, 1, NOW())`,
    [uniqueId, fullName, phone, nickname, password, role, vendorName || null]
  );

  return { insertId: result.insertId, uniqueId };
};

// Check if phone already exists
const phoneExists = async (phone) => {
  const [rows] = await db.execute(
    'SELECT id FROM users WHERE phone = ?',
    [phone]
  );
  return rows.length > 0;
};

// Update last login
const updateLastLogin = async (userId) => {
  await db.execute(
    'UPDATE users SET last_login = NOW() WHERE id = ?',
    [userId]
  );
};

// Update password
const updatePassword = async (phone, hashedPassword) => {
  await db.execute(
    'UPDATE users SET password = ?, updated_at = NOW() WHERE phone = ?',
    [hashedPassword, phone]
  );
};

module.exports = {
  getUserByPhone,
  getUserById,
  createUser,
  phoneExists,
  updateLastLogin,
  updatePassword,
};