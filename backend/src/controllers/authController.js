const mongoose = require('mongoose');
const jwt = require('jsonwebtoken');
const User = require('../models/User');

const signToken = (user) =>
  jwt.sign(
    { id: user._id, role: user.role },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '30d' }
  );

const formatUser = (user) => ({
  id: user._id,
  name: user.name,
  mobile: user.mobile,
  role: user.role,
});

// POST /api/auth/register — Register a standard user account
const registerUser = async (req, res) => {
  try {
    const name = typeof req.body.name === 'string' ? req.body.name.trim() : '';
    const mobile = typeof req.body.mobile === 'string' ? req.body.mobile.trim() : '';
    const password = typeof req.body.password === 'string' ? req.body.password : '';

    if (!name || !mobile || !password) {
      return res.status(400).json({ message: 'Name, mobile, and password are required' });
    }

    const existingUser = await User.findOne({ mobile });
    if (existingUser) {
      return res.status(409).json({ message: 'A user with this mobile number already exists' });
    }

    // Always force 'customer' role on public registration
    const user = await User.create({
      name,
      mobile,
      password,
      role: 'customer',
    });

    const token = signToken(user);

    return res.status(201).json({
      message: 'User registered successfully',
      token,
      user: formatUser(user),
    });
  } catch (error) {
    if (error.name === 'ValidationError') {
      return res.status(400).json({ message: error.message });
    }
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// POST /api/auth/login — Authenticate user or admin and return JWT
const loginUser = async (req, res) => {
  try {
    const mobile = typeof req.body.mobile === 'string' ? req.body.mobile.trim() : '';
    const password = typeof req.body.password === 'string' ? req.body.password : '';

    if (!mobile || !password) {
      return res.status(400).json({ message: 'Mobile and password are required' });
    }

    const user = await User.findOne({ mobile });
    if (!user || !(await user.matchPassword(password))) {
      return res.status(401).json({ message: 'Invalid mobile number or password' });
    }

    const token = signToken(user);

    return res.status(200).json({
      message: 'Logged in successfully',
      token,
      user: formatUser(user),
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// GET /api/auth/me — Get current authenticated user profile
const getMe = async (req, res) => {
  try {
    return res.status(200).json({
      user: formatUser(req.user),
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// GET /api/auth — List all users (Admin only)
const getAllUsers = async (req, res) => {
  try {
    const users = await User.find().select('-password').sort({ createdAt: -1 });
    return res.status(200).json({
      count: users.length,
      users: users.map(formatUser),
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// PUT /api/auth/:id — Update user by ID (Admin only)
const updateUser = async (req, res) => {
  try {
    const { id } = req.params;

    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid user ID format' });
    }

    const user = await User.findById(id);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (typeof req.body.name === 'string') {
      const trimmedName = req.body.name.trim();
      if (!trimmedName) {
        return res.status(400).json({ message: 'Name cannot be empty' });
      }
      user.name = trimmedName;
    }

    if (typeof req.body.mobile === 'string') {
      const trimmedMobile = req.body.mobile.trim();
      if (!trimmedMobile) {
        return res.status(400).json({ message: 'Mobile cannot be empty' });
      }
      user.mobile = trimmedMobile;
    }

    if (req.body.role !== undefined) {
      user.role = req.body.role;
    }

    if (typeof req.body.password === 'string' && req.body.password.length > 0) {
      user.password = req.body.password;
    }

    const updatedUser = await user.save();

    return res.status(200).json({
      message: 'User updated successfully',
      user: formatUser(updatedUser),
    });
  } catch (error) {
    if (error.name === 'ValidationError') {
      return res.status(400).json({ message: error.message });
    }
    if (error.code === 11000) {
      return res.status(409).json({ message: 'A user with this mobile number already exists' });
    }
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// DELETE /api/auth/:id — Delete user by ID (Admin only)
const deleteUser = async (req, res) => {
  try {
    const { id } = req.params;

    if (!mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ message: 'Invalid user ID format' });
    }

    const deletedUser = await User.findByIdAndDelete(id);
    if (!deletedUser) {
      return res.status(404).json({ message: 'User not found' });
    }

    return res.status(200).json({
      message: 'User deleted successfully',
      deletedUserId: deletedUser._id,
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

module.exports = {
  registerUser,
  loginUser,
  getMe,
  getAllUsers,
  updateUser,
  deleteUser,
};