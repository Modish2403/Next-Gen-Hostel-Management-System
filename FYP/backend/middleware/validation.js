const validator = require('validator');

// Email validation
const validateEmail = (email) => {
  if (!email) {
    return { isValid: false, message: 'Email is required' };
  }
  
  if (!validator.isEmail(email)) {
    return { isValid: false, message: 'Please provide a valid email address' };
  }
  
  if (!validator.isLength(email, { min: 5, max: 50 })) {
    return { isValid: false, message: 'Email must be between 5 and 50 characters' };
  }
  
  return { isValid: true, message: 'Valid email' };
};

// Strong password validation
const validatePassword = (password) => {
  if (!password) {
    return { isValid: false, message: 'Password is required' };
  }
  
  if (!validator.isLength(password, { min: 8, max: 128 })) {
    return { isValid: false, message: 'Password must be between 8 and 128 characters' };
  }
  
  // Check for at least one uppercase letter
  if (!/[A-Z]/.test(password)) {
    return { isValid: false, message: 'Password must contain at least one uppercase letter' };
  }
  
  // Check for at least one lowercase letter
  if (!/[a-z]/.test(password)) {
    return { isValid: false, message: 'Password must contain at least one lowercase letter' };
  }
  
  // Check for at least one number
  if (!/\d/.test(password)) {
    return { isValid: false, message: 'Password must contain at least one number' };
  }
  
  // Check for at least one special character
  if (!/[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]/.test(password)) {
    return { isValid: false, message: 'Password must contain at least one special character' };
  }
  
  // Check for common weak passwords
  const commonPasswords = [
    'password', '12345678', '123456789', 'qwerty123', 'abc12345',
    'password123', 'admin123', 'letmein', 'welcome123', 'monkey123'
  ];
  
  if (commonPasswords.includes(password.toLowerCase())) {
    return { isValid: false, message: 'Password is too common. Please choose a stronger password' };
  }
  
  return { isValid: true, message: 'Strong password' };
};

// Name validation
const validateName = (name, fieldName = 'Name') => {
  if (!name) {
    return { isValid: false, message: `${fieldName} is required` };
  }
  
  if (!validator.isLength(name, { min: 2, max: 50 })) {
    return { isValid: false, message: `${fieldName} must be between 2 and 50 characters` };
  }
  
  if (!/^[a-zA-Z\s]+$/.test(name)) {
    return { isValid: false, message: `${fieldName} can only contain letters and spaces` };
  }
  
  return { isValid: true, message: `Valid ${fieldName}` };
};

// Phone number validation
const validatePhone = (phone) => {
  if (!phone) {
    return { isValid: true, message: 'Phone number is optional' }; // Making it optional
  }
  
  // Remove all non-digit characters
  const cleanPhone = phone.replace(/\D/g, '');
  
  if (!validator.isLength(cleanPhone, { min: 10, max: 15 })) {
    return { isValid: false, message: 'Phone number must be between 10 and 15 digits' };
  }
  
  if (!validator.isNumeric(cleanPhone)) {
    return { isValid: false, message: 'Phone number can only contain digits' };
  }
  
  return { isValid: true, message: 'Valid phone number' };
};

// Aadhar number validation
const validateAadhar = (aadhar) => {
  if (!aadhar) {
    return { isValid: true, message: 'Aadhar number is optional' }; // Making it optional
  }
  
  // Remove all non-digit characters
  const cleanAadhar = aadhar.replace(/\D/g, '');
  
  if (!validator.isLength(cleanAadhar, { min: 12, max: 12 })) {
    return { isValid: false, message: 'Aadhar number must be exactly 12 digits' };
  }
  
  if (!validator.isNumeric(cleanAadhar)) {
    return { isValid: false, message: 'Aadhar number can only contain digits' };
  }
  
  return { isValid: true, message: 'Valid Aadhar number' };
};

// Blood group validation
const validateBloodGroup = (bloodGroup) => {
  if (!bloodGroup) {
    return { isValid: true, message: 'Blood group is optional' }; // Making it optional
  }
  
  const validBloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
    'a+', 'a-', 'b+', 'b-', 'ab+', 'ab-', 'o+', 'o-'
  ];
  
  if (!validBloodGroups.includes(bloodGroup.trim())) {
    return { isValid: false, message: 'Invalid blood group. Valid groups: A+, A-, B+, B-, AB+, AB-, O+, O-' };
  }
  
  return { isValid: true, message: 'Valid blood group' };
};

module.exports = {
  validateEmail,
  validatePassword,
  validateName,
  validatePhone,
  validateAadhar,
  validateBloodGroup
};
