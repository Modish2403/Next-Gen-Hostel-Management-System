const express = require('express');
const router = express.Router();
const User = require('../models/User');
const Room = require('../models/Room');
const Payment = require('../models/Payment');
const OldUser = require('../models/OldUser');
const Complaint = require('../models/Complaint');
const Attendance = require('../models/Attendance');
const RoomRequest = require('../models/RoomRequest');
const Suggestion = require('../models/Suggestion');

// Clear all system data (Students, Rooms, Payments, etc.)
router.post('/clear-data', async (req, res) => {
  try {
    // Delete all documents in operational collections
    await Promise.all([
      User.deleteMany({ role: 'student' }),
      Room.deleteMany({}),
      Payment.deleteMany({}),
      OldUser.deleteMany({}),
      Complaint.deleteMany({}),
      Attendance.deleteMany({}),
      RoomRequest.deleteMany({}),
      Suggestion.deleteMany({})
    ]);

    res.json({ message: 'System data cleared successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
