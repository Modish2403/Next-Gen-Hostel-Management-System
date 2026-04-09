const express = require('express');
const router = express.Router();
const Complaint = require('../models/Complaint');
const { v4: uuidv4 } = require('uuid');

// Get all complaints
router.get('/', async (req, res) => {
  try {
    const complaints = await Complaint.find({}).sort({ timestamp: -1 });
    res.json(complaints);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get complaint by ID
router.get('/:id', async (req, res) => {
  try {
    const complaint = await Complaint.findOne({ id: req.params.id });
    if (!complaint) {
      return res.status(404).json({ error: 'Complaint not found' });
    }
    res.json(complaint);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Create complaint
router.post('/', async (req, res) => {
  try {
    const complaintData = req.body;
    complaintData.id = complaintData.id || uuidv4();
    
    const complaint = new Complaint(complaintData);
    await complaint.save();
    
    res.status(201).json(complaint);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ error: 'Complaint already exists' });
    }
    res.status(500).json({ error: error.message });
  }
});

// Update complaint
router.put('/:id', async (req, res) => {
  try {
    const complaint = await Complaint.findOneAndUpdate(
      { id: req.params.id },
      req.body,
      { new: true, upsert: true }
    );
    res.json(complaint);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Delete complaint
router.delete('/:id', async (req, res) => {
  try {
    const complaint = await Complaint.findOneAndDelete({ id: req.params.id });
    if (!complaint) {
      return res.status(404).json({ error: 'Complaint not found' });
    }
    res.json({ message: 'Complaint deleted successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get complaints by student ID
router.get('/student/:studentId', async (req, res) => {
  try {
    const complaints = await Complaint.find({ studentId: req.params.studentId }).sort({ timestamp: -1 });
    res.json(complaints);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get complaints by status
router.get('/status/:status', async (req, res) => {
  try {
    const complaints = await Complaint.find({ status: req.params.status }).sort({ timestamp: -1 });
    res.json(complaints);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
