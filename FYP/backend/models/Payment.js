const mongoose = require('mongoose');

const paymentSchema = new mongoose.Schema({
  id: {
    type: String,
    required: true,
    unique: true
  },
  studentId: {
    type: String,
    required: true,
    ref: 'User'
  },
  amount: {
    type: Number,
    required: true
  },
  type: {
    type: String,
    enum: ['rent', 'mess', 'electricity', 'water', 'other'],
    default: 'rent'
  },
  category: {
    type: String
  },
  month: {
    type: String,
    default: function() {
      return new Date().toLocaleString('en-US', { month: 'long' });
    }
  },
  year: {
    type: Number,
    default: function() {
      return new Date().getFullYear();
    }
  },
  status: {
    type: String,
    enum: ['pending', 'paid', 'completed', 'overdue', 'approved', 'rejected'],
    default: 'pending'
  },
  date: {
    type: Date,
    default: Date.now
  },
  method: String,
  paymentMethod: String,
  transactionId: String,
  createdAt: {
    type: Date,
    default: Date.now
  },
  updatedAt: {
    type: Date,
    default: Date.now
  }
});

paymentSchema.pre('save', function(next) {
  this.updatedAt = Date.now();
  // Sync method and paymentMethod
  if (this.method && !this.paymentMethod) {
    this.paymentMethod = this.method;
  }
  if (this.paymentMethod && !this.method) {
    this.method = this.paymentMethod;
  }
  next();
});

module.exports = mongoose.model('Payment', paymentSchema);
