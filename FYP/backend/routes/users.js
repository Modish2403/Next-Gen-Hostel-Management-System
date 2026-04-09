const express = require('express');
const router = express.Router();
const User = require('../models/User');
const { v4: uuidv4 } = require('uuid');
const { validateEmail, validatePassword, validateName, validatePhone, validateAadhar, validateBloodGroup } = require('../middleware/validation');

// Login endpoint
router.post('/login', async (req, res) => {
  try {
    const { identifier, password } = req.body;
    
    // Validate identifier (name or email)
    if (!identifier || identifier.trim() === '') {
      return res.status(400).json({ error: 'Name or email is required' });
    }
    
    // Validate password format (for login, just check if it's provided)
    if (!password || password.trim() === '') {
      return res.status(400).json({ error: 'Password is required' });
    }
    
    // Determine if identifier is an email or a name
    const isEmail = identifier.includes('@');
    let user;
    
    if (isEmail) {
      user = await User.findOne({ email: identifier.toLowerCase(), password });
    } else {
      // Case-insensitive name match
      user = await User.findOne({ name: new RegExp(`^${identifier.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`, 'i'), password });
    }
    
    if (!user) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }
    
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Create user
router.post('/', async (req, res) => {
  try {
    const userData = req.body;
    
    // Validate email
    const emailValidation = validateEmail(userData.email);
    if (!emailValidation.isValid) {
      return res.status(400).json({ error: emailValidation.message });
    }
    
    // Validate strong password
    const passwordValidation = validatePassword(userData.password);
    if (!passwordValidation.isValid) {
      return res.status(400).json({ error: passwordValidation.message });
    }
    
    // Validate name
    const nameValidation = validateName(userData.name);
    if (!nameValidation.isValid) {
      return res.status(400).json({ error: nameValidation.message });
    }
    
    // Validate role
    if (!userData.role || !['admin', 'student'].includes(userData.role)) {
      return res.status(400).json({ error: 'Role must be admin or student' });
    }
    
    // Validate optional fields
    if (userData.fatherName) {
      const fatherNameValidation = validateName(userData.fatherName, 'Father name');
      if (!fatherNameValidation.isValid) {
        return res.status(400).json({ error: fatherNameValidation.message });
      }
    }
    
    if (userData.motherName) {
      const motherNameValidation = validateName(userData.motherName, 'Mother name');
      if (!motherNameValidation.isValid) {
        return res.status(400).json({ error: motherNameValidation.message });
      }
    }
    
    if (userData.parentContact) {
      const phoneValidation = validatePhone(userData.parentContact);
      if (!phoneValidation.isValid) {
        return res.status(400).json({ error: phoneValidation.message });
      }
    }
    
    if (userData.aadharNumber) {
      const aadharValidation = validateAadhar(userData.aadharNumber);
      if (!aadharValidation.isValid) {
        return res.status(400).json({ error: aadharValidation.message });
      }
    }
    
    if (userData.bloodGroup) {
      const bloodGroupValidation = validateBloodGroup(userData.bloodGroup);
      if (!bloodGroupValidation.isValid) {
        return res.status(400).json({ error: bloodGroupValidation.message });
      }
    }
    
    userData.uid = userData.uid || uuidv4();
    
    const user = new User(userData);
    await user.save();
    
    res.status(201).json(user);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ error: 'User with this email already exists' });
    }
    res.status(500).json({ error: error.message });
  }
});

// Get user by ID
router.get('/:uid', async (req, res) => {
  try {
    const user = await User.findOne({ uid: req.params.uid });
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get users by role
router.get('/role/:role', async (req, res) => {
  try {
    const users = await User.find({ role: req.params.role });
    res.json(users);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get users by IDs (batch)
router.post('/batch', async (req, res) => {
  try {
    const { uids } = req.body;
    const users = await User.find({ uid: { $in: uids } });
    res.json(users);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Update user
router.put('/:uid', async (req, res) => {
  try {
    const userData = req.body;
    
    // Validate email if provided
    if (userData.email) {
      const emailValidation = validateEmail(userData.email);
      if (!emailValidation.isValid) {
        return res.status(400).json({ error: emailValidation.message });
      }
    }
    
    // Validate password if provided
    if (userData.password) {
      const passwordValidation = validatePassword(userData.password);
      if (!passwordValidation.isValid) {
        return res.status(400).json({ error: passwordValidation.message });
      }
    }
    
    // Validate name if provided
    if (userData.name) {
      const nameValidation = validateName(userData.name);
      if (!nameValidation.isValid) {
        return res.status(400).json({ error: nameValidation.message });
      }
    }
    
    // Validate role if provided
    if (userData.role && !['admin', 'student'].includes(userData.role)) {
      return res.status(400).json({ error: 'Role must be admin or student' });
    }
    
    // Validate optional fields if provided
    if (userData.fatherName) {
      const fatherNameValidation = validateName(userData.fatherName, 'Father name');
      if (!fatherNameValidation.isValid) {
        return res.status(400).json({ error: fatherNameValidation.message });
      }
    }
    
    if (userData.motherName) {
      const motherNameValidation = validateName(userData.motherName, 'Mother name');
      if (!motherNameValidation.isValid) {
        return res.status(400).json({ error: motherNameValidation.message });
      }
    }
    
    if (userData.parentContact) {
      const phoneValidation = validatePhone(userData.parentContact);
      if (!phoneValidation.isValid) {
        return res.status(400).json({ error: phoneValidation.message });
      }
    }
    
    if (userData.aadharNumber) {
      const aadharValidation = validateAadhar(userData.aadharNumber);
      if (!aadharValidation.isValid) {
        return res.status(400).json({ error: aadharValidation.message });
      }
    }
    
    if (userData.bloodGroup) {
      const bloodGroupValidation = validateBloodGroup(userData.bloodGroup);
      if (!bloodGroupValidation.isValid) {
        return res.status(400).json({ error: bloodGroupValidation.message });
      }
    }
    
    const user = await User.findOneAndUpdate(
      { uid: req.params.uid },
      userData,
      { new: true, upsert: true }
    );
    res.json(user);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ error: 'User with this email already exists' });
    }
    res.status(500).json({ error: error.message });
  }
});

// Delete user
router.delete('/:uid', async (req, res) => {
  try {
    // Remove user from any room allocations
    const Room = require('../models/Room');
    await Room.updateMany(
      { occupantIds: req.params.uid },
      { $pull: { occupantIds: req.params.uid } }
    );

    const user = await User.findOneAndDelete({ uid: req.params.uid });
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json({ message: 'User deleted successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get all users
router.get('/', async (req, res) => {
  try {
    const users = await User.find({});
    res.json(users);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
