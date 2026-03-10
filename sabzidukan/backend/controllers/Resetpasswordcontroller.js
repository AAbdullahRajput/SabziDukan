const bcrypt = require('bcryptjs');
const admin = require('../config/firebaseAdmin');
const { getUserByPhone, updatePassword } = require('../models/userModel');

const resetPassword = async (req, res) => {
  try {
    const { phone, newPassword, firebaseToken } = req.body;

    // Validate inputs
    if (!phone || !newPassword || !firebaseToken) {
      return res.status(400).json({
        success: false,
        message: 'phone, newPassword, and firebaseToken are required',
      });
    }

    if (newPassword.length < 6) {
      return res.status(400).json({
        success: false,
        message: 'Password must be at least 6 characters',
      });
    }

    // Verify Firebase Token
    let decodedToken;
    try {
      decodedToken = await admin.auth().verifyIdToken(firebaseToken);
    } catch (err) {
      return res.status(401).json({
        success: false,
        message: 'Invalid or expired verification token. Please try again.',
      });
    }

    // Normalize phone helper
    const normalizePhone = (p) => {
      const cleaned = p.replace(/[\s\-]/g, '');
      if (cleaned.startsWith('0')) return `+92${cleaned.slice(1)}`;
      if (cleaned.startsWith('+')) return cleaned;
      return `+92${cleaned}`;
    };

    // Check phone matches Firebase token
    const tokenPhone = decodedToken.phone_number;
    const requestPhone = normalizePhone(phone);

    if (tokenPhone !== requestPhone) {
      return res.status(403).json({
        success: false,
        message: 'Phone number does not match verification token.',
      });
    }

    // Find user in DB (try both formats)
    let user = await getUserByPhone(phone);
    if (!user) {
      const localPhone = phone.startsWith('+92')
        ? '0' + phone.slice(3)
        : phone;
      user = await getUserByPhone(localPhone);
    }

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'No account found with this phone number.',
      });
    }

    // Hash and save new password
    const hashedPassword = await bcrypt.hash(newPassword, 12);
    await updatePassword(user.phone, hashedPassword);

    return res.status(200).json({
      success: true,
      message: 'Password reset successfully.',
    });

  } catch (error) {
    console.error('resetPassword error:', error);
    return res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

module.exports = { resetPassword };