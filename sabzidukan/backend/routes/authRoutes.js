const express = require('express');
const router = express.Router();
const { register, login } = require('../controllers/authController');
const { resetPassword } = require('../controllers/resetPasswordController');
const { validateRegister, validateLogin } = require('../middleware/validate');

// POST /api/auth/register
router.post('/register', validateRegister, register);

// POST /api/auth/login
router.post('/login', validateLogin, login);

// POST /api/auth/reset-password
router.post('/reset-password', resetPassword);

module.exports = router;