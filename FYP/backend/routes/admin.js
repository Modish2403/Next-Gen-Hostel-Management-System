const express = require('express');
const router = express.Router();
const User = require('../models/User');

const Room = require('../models/Room');
const Complaint = require('../models/Complaint');
const Payment = require('../models/Payment');
const Attendance = require('../models/Attendance');

// Get admin stats
router.get('/stats', async (req, res) => {
  try {
    const hostels = 1; // Single hostel system
    const rooms = await Room.countDocuments();
    const complaints = await Complaint.find({ status: 'pending' }).countDocuments();

    res.json({
      hostels,
      rooms,
      pendingComplaints: complaints
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get overview stats
router.get('/overview', async (req, res) => {
  try {
    const students = await User.countDocuments({ role: 'student' });
    const rooms = await Room.find({});

    let occupied = 0;
    let full = 0;
    let available = 0;

    rooms.forEach(room => {
      const count = room.occupantIds ? room.occupantIds.length : 0;
      if (count > 0) occupied++;
      if (count >= room.capacity) {
        full++;
      } else {
        available++;
      }
    });

    const payments = await Payment.find({});
    let totalRevenue = 0;
    let monthRevenue = 0;
    let todayRevenue = 0;

    const now = new Date();
    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
    const todayStr = now.toISOString().split('T')[0];

    payments.forEach(payment => {
      const amt = payment.amount || 0;
      totalRevenue += amt;

      if (payment.date) {
        const d = new Date(payment.date);
        if (d >= startOfMonth) {
          monthRevenue += amt;
        }
        if (payment.date.toString().startsWith(todayStr)) {
          todayRevenue += amt;
        }
      }
    });

    const todayAttendance = await Attendance.find({ date: { $regex: `^${todayStr}` } });
    let present = 0;
    let absent = 0;

    todayAttendance.forEach(a => {
      if (a.status === 'present') present++;
      if (a.status === 'absent') absent++;
    });

    res.json({
      totalStudents: students,
      totalRooms: rooms.length,
      occupiedRooms: occupied,
      availableRooms: available,
      fullRooms: full,
      totalRevenue,
      monthRevenue,
      todayRevenue,
      presentToday: present,
      absentToday: absent
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
