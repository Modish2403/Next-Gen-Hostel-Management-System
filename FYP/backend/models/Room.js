const mongoose = require('mongoose');

const roomSchema = new mongoose.Schema({
  id: {
    type: String,
    required: true,
    unique: true
  },
  roomNumber: {
    type: String,
    required: true
  },
  capacity: {
    type: Number,
    required: true
  },
  occupantIds: [{
    type: String,
    ref: 'User'
  }],
  floor: {
    type: Number,
    default: 1
  },
  type: {
    type: String,
    enum: [
      'Standard',
      'Single AC',
      'Single Non-AC',
      'Double AC',
      'Double Non-AC'
    ],
    default: 'Standard'
  },
  baseRent: {
    type: Number,
    default: 0
  },
  maintenanceFee: {
    type: Number,
    default: 0
  },
  electricityFee: {
    type: Number,
    default: 0
  },
  rent: {
    type: Number,
    default: 0
  },
  createdAt: {
    type: Date,
    default: Date.now
  },
  updatedAt: {
    type: Date,
    default: Date.now
  }
});

roomSchema.pre('save', function (next) {
  this.updatedAt = Date.now();
  next();
});

module.exports = mongoose.model('Room', roomSchema);
