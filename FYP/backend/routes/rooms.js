const express = require('express');
const router = express.Router();
const Room = require('../models/Room');
const { v4: uuidv4 } = require('uuid');

// Get all rooms
router.get('/', async (req, res) => {
  try {
    const rooms = await Room.find({});
    res.json(rooms);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get room by ID
router.get('/:id', async (req, res) => {
  try {
    const room = await Room.findOne({ id: req.params.id });
    if (!room) {
      return res.status(404).json({ error: 'Room not found' });
    }
    res.json(room);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// (Removed get rooms by hostel ID)

// Create room
router.post('/', async (req, res) => {
  try {
    const roomData = req.body;
    roomData.id = roomData.id || uuidv4();

    const room = new Room(roomData);
    await room.save();

    res.status(201).json(room);
  } catch (error) {
    if (error.code === 11000) {
      return res.status(400).json({ error: 'Room already exists' });
    }
    res.status(500).json({ error: error.message });
  }
});

// Update room
router.put('/:id', async (req, res) => {
  try {
    const room = await Room.findOneAndUpdate(
      { id: req.params.id },
      req.body,
      { new: true, upsert: true }
    );
    res.json(room);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Update room occupants
router.put('/:id/occupants', async (req, res) => {
  try {
    const { occupantIds } = req.body;
    const room = await Room.findOneAndUpdate(
      { id: req.params.id },
      { occupantIds },
      { new: true }
    );
    res.json(room);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Delete room
router.delete('/:id', async (req, res) => {
  try {
    const room = await Room.findOneAndDelete({ id: req.params.id });
    if (!room) {
      return res.status(404).json({ error: 'Room not found' });
    }
    res.json({ message: 'Room deleted successfully' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Get student's room
router.get('/student/:studentId', async (req, res) => {
  try {
    const room = await Room.findOne({ occupantIds: req.params.studentId });
    if (!room) {
      return res.status(404).json({ error: 'Room not found for this student' });
    }
    res.json(room);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
