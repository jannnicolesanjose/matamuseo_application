# Firebase Email Setup Guide

## Why emails aren't being received

Firebase Auth emails are not being delivered because the email templates and sender configuration need to be set up in the Firebase Console.

## Step-by-Step Setup

### 1. Go to Firebase Console
1. Open [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `matamuseo-62f31`

### 2. Configure Authentication
1. Go to **Authentication** → **Templates**
2. Click on **Password reset** template
3. Enable the template if it's not already enabled
4. Customize the email template:
   - **Sender name**: MataMuseo Admin
   - **Subject**: Reset your MataMuseo Admin password
   - **Body**: Customize the email content

### 3. Configure Authorized Domains
1. Go to **Authentication** → **Settings** → **Authorized domains**
2. Add your domain if not already present:
   - `localhost` (for development)
   - Your production domain (if any)

### 4. Configure Email Action Settings
1. Go to **Authentication** → **Settings** → **Action code settings**
2. Set the following:
   - **Authorized domains**: Add your domains
   - **Link generation**: Use the default Firebase link

### 5. Test Email Delivery
1. Use the test password reset feature in your app
2. Check the email inbox (including spam folder)
3. If still not working, check Firebase Console logs

## Alternative: Use Custom Email Service

If Firebase emails still don't work, you can integrate a custom email service:

### Option 1: EmailJS (Recommended)
1. Sign up at [EmailJS](https://www.emailjs.com/)
2. Configure your email service (Gmail, Outlook, etc.)
3. Get your service ID, template ID, and public key
4. Update the auth service to use EmailJS

### Option 2: SendGrid
1. Sign up at [SendGrid](https://sendgrid.com/)
2. Get API key
3. Integrate with Firebase Functions

## Troubleshooting

### Check Firebase Console Logs
1. Go to **Authentication** → **Users**
2. Look for the user who requested password reset
3. Check if there are any error logs

### Common Issues
1. **Email in spam folder**: Check spam/junk folder
2. **Domain not authorized**: Add domain to authorized domains
3. **Template not enabled**: Enable password reset template
4. **Rate limiting**: Firebase has rate limits for emails

### Test with Console
You can test email sending directly from Firebase Console:
1. Go to **Authentication** → **Users**
2. Find a user
3. Click on the user
4. Click "Reset password"
5. Check if email is received

## Code Changes Made

The app now:
1. ✅ Prevents auto-login after account creation
2. ✅ Signs out immediately after creating Firebase Auth accounts
3. ✅ Uses proper Firebase Auth password reset
4. ✅ Handles email delivery errors gracefully

## Next Steps

1. Follow the Firebase Console setup above
2. Test the password reset flow
3. If emails still don't work, consider using EmailJS as backup
4. Monitor Firebase Console for any errors
