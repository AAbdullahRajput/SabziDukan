const jwt = require('jsonwebtoken');

const verifyToken = (req, res, next) => {
  try {
    // Get token from header
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Access denied. No token provided.',
      });
    }

    const token = authHeader.split(' ')[1];

    // Verify token
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    req.user = decoded;
    next();
  } catch (error) {
    return res.status(401).json({
      success: false,
      message: 'Invalid or expired token. Please login again.',
    });
  }
};

// Check if user is owner
const isOwner = (req, res, next) => {
  if (req.user.role !== 'owner') {
    return res.status(403).json({
      success: false,
      message: 'Access denied. Owner only.',
    });
  }
  next();
};

// Check if user is manager or owner
const isManager = (req, res, next) => {
  if (req.user.role !== 'manager' && req.user.role !== 'owner') {
    return res.status(403).json({
      success: false,
      message: 'Access denied. Manager or Owner only.',
    });
  }
  next();
};

// Check if user is employee, manager or owner
const isEmployee = (req, res, next) => {
  const allowedRoles = ['employee', 'manager', 'owner'];
  if (!allowedRoles.includes(req.user.role)) {
    return res.status(403).json({
      success: false,
      message: 'Access denied.',
    });
  }
  next();
};

module.exports = { verifyToken, isOwner, isManager, isEmployee };