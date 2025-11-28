// Test file to verify EmailJS setup
// Run this with: dart test_email_setup.dart

import 'package:emailjs/emailjs.dart';

void main() async {
  print('Testing EmailJS setup...');
  
  // Test with placeholder credentials
  const String serviceId = 'YOUR_SERVICE_ID';
  const String templateId = 'YOUR_TEMPLATE_ID';
  const String publicKey = 'YOUR_PUBLIC_KEY';
  
  try {
    // Initialize EmailJS
    init(Options(publicKey: publicKey));
    print('✅ EmailJS initialized successfully');
    
    // Test email parameters
    Map<String, dynamic> templateParams = {
      'to_email': 'test@example.com',
      'to_name': 'Test User',
      'otp_code': '123456',
      'app_name': 'MataMuseo Admin',
      'expiry_time': '5 minutes',
    };
    
    print('✅ Template parameters prepared');
    print('📧 Email would be sent to: ${templateParams['to_email']}');
    print('🔑 OTP Code: ${templateParams['otp_code']}');
    
    // Note: This will fail with placeholder credentials, but that's expected
    print('⚠️  To send real emails, replace the placeholder credentials with your actual EmailJS credentials');
    
  } catch (e) {
    print('❌ Error: $e');
    print('💡 This is expected with placeholder credentials');
  }
  
  print('\n📋 Next steps:');
  print('1. Sign up at https://www.emailjs.com/');
  print('2. Create an email service and template');
  print('3. Replace YOUR_SERVICE_ID, YOUR_TEMPLATE_ID, and YOUR_PUBLIC_KEY');
  print('4. Enable "Allow EmailJS API for non-browser applications" in your EmailJS account');
}
