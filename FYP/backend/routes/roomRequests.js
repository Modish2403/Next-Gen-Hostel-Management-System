const express = require('express');
const router = express.Router();
const RoomRequest = require('../models/RoomRequest');
const { v4: uuidv4 } = require('uuid');

// Get all requests
router.get('/', async (req, res) => {
  try {
    const requests = await RoomRequest.find({}).sort({ timestamp: -1 });
    res.json(requests);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get requests by status
router.get('/status/:status', async (req, res) => {
  try {
    const requests = await RoomRequest.find({ status: req.params.status }).sort({ timestamp: -1 });
    res.json(requests);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get request by student ID
router.get('/student/:studentId', async (req, res) => {
  try {
    const requests = await RoomRequest.find({ studentId: req.params.studentId }).sort({ timestamp: -1 });
    res.json(requests);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Create request
router.post('/', async (req, res) => {
  try {
    const requestData = req.body;
    requestData.id = requestData.id || uuidv4();
    
    // Ensure we don't already have a pending request for this student
    const existing = await RoomRequest.findOne({ studentId: requestData.studentId, status: 'pending' });
    if (existing) {
      return res.status(400).json({ error: 'You already have a pending room change request.' });
    }

    const request = new RoomRequest(requestData);
    await request.save();
    
    res.status(201).json(request);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Update request status
router.put('/:id/status', async (req, res) => {
  try {
    const { status } = req.body;
    const request = await RoomRequest.findOneAndUpdate(
      { id: req.params.id },
      { status },
      { new: true }
    );
    if (!request) {
      return res.status(404).json({ error: 'Request not found' });
    }
    res.json(request);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Delete request
router.delete('/:id', async (req, res) => {
  try {
    const request = await RoomRequest.findOneAndDelete({ id: req.params.id });
    if (!request) {
      return res.status(404).json({ error: 'Request not found' });
    }
    res.json({ message: 'Request deleted successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
