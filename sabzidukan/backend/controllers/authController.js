const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const {
  getUserByPhone,
  getUserById,
  createUser,
  phoneExists,
  updateLastLogin,
} = require('../models/userModel');

// ── REGISTER ──────────────────────────────────────────
const register = async (req, res) => {
  try {
    const { fullName, phone, nickname, password, isVendor, vendorName } =
      req.body;

    // Check if phone already registered
    const exists = await phoneExists(phone);
    if (exists) {
      return res.status(400).json({
        success: false,
        message: 'Phone number already registered',
      });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 12);

    // Set role
    const role = isVendor ? 'customer_vendor' : 'customer';

    // Create user
    const { insertId, uniqueId } = await createUser({
      fullName,
      phone,
      nickname,
      password: hashedPassword,
      role,
      vendorName: isVendor ? vendorName : null,
    });

    // Generate token
    const token = jwt.sign(
      { id: insertId, uniqueId, role },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN }
    );

    return res.status(201).json({
      success: true,
      message: 'Account created successfully',
      data: {
        uniqueId,
        fullName,
        phone,
        nickname,
        role,
        token,
      },
    });
  } catch (error) {
    console.error('Register error:', error.message);
    return res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

// ── LOGIN ──────────────────────────────────────────────
const login = async (req, res) => {
  try {
    const { identifier, password } = req.body;

    // Find user by phone or unique ID
    let user = await getUserByPhone(identifier);
    if (!user) {
      user = await getUserById(identifier);
    }

    // User not found
    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Invalid phone number, ID, or password',
      });
    }

    // Check if account is active
    if (!user.is_active) {
      return res.status(403).json({
        success: false,
        message: 'Your account has been deactivated. Contact the owner.',
      });
    }

    // Check password
    const isPasswordValid = await bcrypt.compare(password, user.password);
    if (!isPasswordValid) {
      return res.status(401).json({
        success: false,
        message: 'Invalid phone number, ID, or password',
      });
    }

    // Update last login
    await updateLastLogin(user.id);

    // Generate token
    const token = jwt.sign(
      { id: user.id, uniqueId: user.unique_id, role: user.role },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN }
    );

    return res.status(200).json({
      success: true,
      message: 'Login successful',
      data: {
        uniqueId: user.unique_id,
        fullName: user.full_name,
        phone: user.phone,
        nickname: user.nickname,
        role: user.role,
        token,
      },
    });
  } catch (error) {
    console.error('Login error:', error.message);
    return res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

module.exports = { register, login };