const mongoose = require('mongoose');

const menuSchema = new mongoose.Schema({
    day: {
        type: String,
        required: true,
        unique: true,
        enum: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
    },
    breakfast: {
        type: String,
        default: ''
    },
    lunch: {
        type: String,
        default: ''
    },
    snacks: {
        type: String,
        default: ''
    },
    dinner: {
        type: String,
        default: ''
    },
    updatedAt: {
        type: Date,
        default: Date.now
    }
});

menuSchema.pre('save', function (next) {
    this.updatedAt = Date.now();
    next();
});

module.exports = mongoose.model('Menu', menuSchema);
