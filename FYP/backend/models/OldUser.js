const mongoose = require('mongoose');

const oldUserSchema = new mongoose.Schema({
  uid: {
    type: String,
    required: true
  },
  email: {
    type: String,
    required: true,
    lowercase: true
  },
  password: {
    type: String,
    required: true
  },
  name: {
    type: String,
    required: true
  },
  role: {
    type: String,
    enum: ['admin', 'student'],
    required: true
  },
  fatherName: String,
  motherName: String,
  parentContact: String,
  state: String,
  district: String,
  address: String,
  aadharNumber: String,
  bloodGroup: String,
  createdAt: {
    type: Date
  },
  updatedAt: {
    type: Date
  },
  deletedAt: {
    type: Date,
    default: Date.now
  },
  totalPaid: {
    type: Number,
    default: 0
  },
  lastRoom: String,
  stayDurationDays: {
    type: Number,
    default: 0
  },
  paymentHistory: [{
    amount: Number,
    date: Date,
    status: String,
    type: String,
    transactionId: String
  }]
});

module.exports = mongoose.model('OldUser', oldUserSchema);
