class ValidationUtils {
  // Email validation
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }

    // Basic email regex pattern
    final emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }

    if (value.length < 5 || value.length > 50) {
      return 'Email must be between 5 and 50 characters';
    }

    return null;
  }

  // Strong password validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 8 || value.length > 128) {
      return 'Password must be between 8 and 128 characters';
    }

    // Check for at least one uppercase letter
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }

    // Check for at least one lowercase letter
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }

    // Check for at least one number
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    // Check for at least one special character
    if (!value.contains(RegExp(r'[!@#$%^&*()_+\-=\[\]{};:"\\|,.<>\/?]'))) {
      return 'Password must contain at least one special character';
    }

    // Check for common weak passwords
    final commonPasswords = [
      'password',
      '12345678',
      '123456789',
      'qwerty123',
      'abc12345',
      'password123',
      'admin123',
      'letmein',
      'welcome123',
      'monkey123'
    ];

    if (commonPasswords.contains(value.toLowerCase())) {
      return 'Password is too common. Please choose a stronger password';
    }

    return null;
  }

  // Name validation
  static String? validateName(String? value, {String fieldName = 'Name'}) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }

    if (value.length < 2 || value.length > 50) {
      return '$fieldName must be between 2 and 50 characters';
    }

    // Only letters and spaces allowed
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return '$fieldName can only contain letters and spaces';
    }

    return null;
  }

  // Phone number validation
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Phone is optional
    }

    // Remove all non-digit characters
    final cleanPhone = value.replaceAll(RegExp(r'\D'), '');

    if (cleanPhone.length < 10 || cleanPhone.length > 15) {
      return 'Phone number must be between 10 and 15 digits';
    }

    if (!RegExp(r'^[0-9]+$').hasMatch(cleanPhone)) {
      return 'Phone number can only contain digits';
    }

    return null;
  }

  // Aadhar number validation
  static String? validateAadhar(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Aadhar is optional
    }

    // Remove all non-digit characters
    final cleanAadhar = value.replaceAll(RegExp(r'\D'), '');

    if (cleanAadhar.length != 12) {
      return 'Aadhar number must be exactly 12 digits';
    }

    if (!RegExp(r'^[0-9]+$').hasMatch(cleanAadhar)) {
      return 'Aadhar number can only contain digits';
    }

    return null;
  }

  // Blood group validation
  static String? validateBloodGroup(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Blood group is optional
    }

    final validBloodGroups = [
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
      'O+',
      'O-',
      'a+',
      'a-',
      'b+',
      'b-',
      'ab+',
      'ab-',
      'o+',
      'o-'
    ];

    if (!validBloodGroups.contains(value.trim())) {
      return 'Invalid blood group. Valid groups: A+, A-, B+, B-, AB+, AB-, O+, O-';
    }

    return null;
  }

  // General required field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  // Validate dropdown selection
  static String? validateDropdown(String? value, String fieldName) {
    if (value == null || value.isEmpty || value == 'Select') {
      return 'Please select $fieldName';
    }
    return null;
  }

  // Password confirmation validation
  static String? validatePasswordConfirmation(
      String? password, String? confirmPassword) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Please confirm your password';
    }

    if (password != confirmPassword) {
      return 'Passwords do not match';
    }

    return null;
  }

  // Get password strength indicator
  static PasswordStrength getPasswordStrength(String password) {
    int score = 0;

    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#$%^&*()_+\-=\[\]{};:"\\|,.<>\/?]'))) {
      score++;
    }

    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  // Get password strength text
  static String getPasswordStrengthText(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return 'Weak password';
      case PasswordStrength.medium:
        return 'Medium strength';
      case PasswordStrength.strong:
        return 'Strong password';
    }
  }

  // Get password strength color
  static String getPasswordStrengthColor(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return '#FF5252'; // Red
      case PasswordStrength.medium:
        return '#FF9800'; // Orange
      case PasswordStrength.strong:
        return '#4CAF50'; // Green
    }
  }
}

enum PasswordStrength { weak, medium, strong }
