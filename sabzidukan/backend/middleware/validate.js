const { body, validationResult } = require('express-validator');

// Handle validation errors
const handleValidationErrors = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      success: false,
      message: errors.array()[0].msg,
      errors: errors.array(),
    });
  }
  next();
};

// Register validation rules
const validateRegister = [
  body('fullName')
    .notEmpty()
    .withMessage('Full name is required')
    .isLength({ min: 2 })
    .withMessage('Full name must be at least 2 characters'),

  body('phone')
    .notEmpty()
    .withMessage('Phone number is required')
    .matches(/^03[0-9]{9}$/)
    .withMessage('Enter a valid Pakistani phone number (03XXXXXXXXX)'),

  body('nickname')
    .notEmpty()
    .withMessage('Nickname is required')
    .isLength({ min: 2 })
    .withMessage('Nickname must be at least 2 characters'),

  body('password')
    .notEmpty()
    .withMessage('Password is required')
    .isLength({ min: 6 })
    .withMessage('Password must be at least 6 characters'),

  body('isVendor')
    .optional(),

  body('vendorName')
    .if(body('isVendor').equals('true'))
    .notEmpty()
    .withMessage('Vendor name is required when registering as vendor'),

  handleValidationErrors,
];

// Login validation rules
const validateLogin = [
  body('identifier')
    .notEmpty()
    .withMessage('Phone number or ID is required'),

  body('password')
    .notEmpty()
    .withMessage('Password is required'),

  handleValidationErrors,
];

module.exports = { validateRegister, validateLogin };