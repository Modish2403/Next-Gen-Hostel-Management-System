const express = require('express');
const router = express.Router();
const Attendance = require('../models/Attendance');
const { v4: uuidv4 } = require('uuid');

// Get all attendance records
router.get('/', async (req, res) => {
  try {
    const attendance = await Attendance.find({}).sort({ date: -1 });
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get attendance by ID
router.get('/:id', async (req, res) => {
  try {
    const attendance = await Attendance.findOne({ id: req.params.id });
    if (!attendance) {
      return res.status(404).json({ error: 'Attendance record not found' });
    }
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Create attendance record
router.post('/', async (req, res) => {
  try {
    const attendanceData = req.body;
    attendanceData.id = attendanceData.id || uuidv4();
    
    const attendance = new Attendance(attendanceData);
    await attendance.save();
    
    res.status(201).json(attendance);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ error: 'Attendance record already exists' });
    }
    res.status(500).json({ error: error.message });
  }
});

// Update attendance
router.put('/:id', async (req, res) => {
  try {
    const attendance = await Attendance.findOneAndUpdate(
      { id: req.params.id },
      req.body,
      { new: true, upsert: true }
    );
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Delete attendance
router.delete('/:id', async (req, res) => {
  try {
    const attendance = await Attendance.findOneAndDelete({ id: req.params.id });
    if (!attendance) {
      return res.status(404).json({ error: 'Attendance record not found' });
    }
    res.json({ message: 'Attendance record deleted successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get attendance by student ID
router.get('/student/:studentId', async (req, res) => {
  try {
    const attendance = await Attendance.find({ studentId: req.params.studentId }).sort({ date: -1 });
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get attendance by date
router.get('/date/:date', async (req, res) => {
  try {
    const attendance = await Attendance.find({ date: { $regex: `^${req.params.date}` } }).sort({ date: -1 });
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get attendance by student and date range
router.get('/student/:studentId/from/:fromDate/to/:toDate', async (req, res) => {
  try {
    const { studentId, fromDate, toDate } = req.params;
    const attendance = await Attendance.find({
      studentId,
      date: { $gte: fromDate, $lte: toDate }
    }).sort({ date: -1 });
    res.json(attendance);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
