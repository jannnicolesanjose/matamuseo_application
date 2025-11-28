# Email Setup Instructions for Password Reset

## Current Status
❌ **OTP emails are NOT being sent to users' email addresses**
✅ **OTP is stored in Firestore and can be verified**
✅ **Password reset functionality works (if OTP is known)**

## Problem
The current implementation only prints the OTP to the console for testing purposes. Users cannot receive the OTP in their actual email inbox.

## Solutions

### Option 1: EmailJS (Recommended - Free & Easy)
1. **Sign up at EmailJS**: https://www.emailjs.com/
2. **Create an Email Service**:
   - Go to Email Services
   - Add Gmail, Outlook, or any email service
   - Follow the setup instructions
3. **Create an Email Template**:
   - Go to Email Templates
   - Create a new template with these variables:
     - `{{to_name}}` - Admin username
     - `{{otp_code}}` - 6-digit OTP
     - `{{app_name}}` - MataMuseo Admin
     - `{{expiry_time}}` - 5 minutes
4. **Get your credentials**:
   - Service ID
   - Template ID
   - Public Key
5. **Update the code**:
   - Replace `YOUR_SERVICE_ID` in `lib/services/auth.dart`
   - Replace `YOUR_TEMPLATE_ID` in `lib/services/auth.dart`
   - Replace `YOUR_PUBLIC_KEY` in `lib/services/auth.dart`
6. **Enable API for non-browser apps**:
   - Go to Account → Security
   - Check "Allow EmailJS API for non-browser applications"

### Option 2: Firebase Functions (Production Ready)
1. **Create a Firebase Function**:
```javascript
const functions = require('firebase-functions');
const nodemailer = require('nodemailer');

exports.sendOTPEmail = functions.https.onCall(async (data, context) => {
  const { email, otp, username } = data;
  
  const transporter = nodemailer.createTransporter({
    service: 'gmail', // or your preferred service
    auth: {
      user: 'your-email@gmail.com',
      pass: 'your-app-password'
    }
  });
  
  const mailOptions = {
    from: 'your-email@gmail.com',
    to: email,
    subject: 'Password Reset OTP - MataMuseo Admin',
    html: `
      <h2>Password Reset Request</h2>
      <p>Hello ${username},</p>
      <p>You requested a password reset for your MataMuseo Admin account.</p>
      <p><strong>Your OTP code is: ${otp}</strong></p>
      <p>This code will expire in 5 minutes.</p>
      <p>If you did not request this, please ignore this email.</p>
    `
  };
  
  await transporter.sendMail(mailOptions);
  return { success: true };
});
```

2. **Update the Flutter code** to call this function instead of EmailJS.

### Option 3: Simple HTTP Service (Quick Fix)
Use a service like SendGrid, Mailgun, or AWS SES with HTTP requests.

## Current Workaround
For now, the OTP is printed to the console. To test password reset:
1. Check the console/logs for the OTP
2. Use that OTP in the app to reset the password
3. The new password will be saved to Firestore

## Testing the Current Implementation
1. Go to forgot password screen
2. Enter an admin email (like admin@matamuseo.com)
3. Check the console for the OTP
4. Use that OTP to reset the password
5. Try logging in with the new password

## Next Steps
1. Choose one of the email solutions above
2. Set up the email service
3. Update the credentials in the code
4. Test with real email addresses
5. Deploy to production

## Important Notes
- The OTP is stored in Firestore with 5-minute expiration
- Password reset updates the admin's password in Firestore
- The system works end-to-end, just needs email delivery
- Default admin email is set to admin@matamuseo.com
