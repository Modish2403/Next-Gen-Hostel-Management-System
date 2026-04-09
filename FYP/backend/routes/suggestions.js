const express = require('express');
const router = express.Router();
const Suggestion = require('../models/Suggestion');

// Get all suggestions (for admin)
router.get('/', async (req, res) => {
    try {
        const suggestions = await Suggestion.find({}).sort({ date: -1 });
        res.json(suggestions);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Post a new suggestion (from student)
router.post('/', async (req, res) => {
    try {
        const { studentId, studentName, suggestion } = req.body;
        const newSuggestion = new Suggestion({
            studentId,
            studentName,
            suggestion
        });
        await newSuggestion.save();
        res.status(201).json(newSuggestion);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Delete a suggestion (admin use case)
router.delete('/:id', async (req, res) => {
    try {
        await Suggestion.findByIdAndDelete(req.params.id);
        res.json({ message: 'Suggestion deleted' });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

module.exports = router;
