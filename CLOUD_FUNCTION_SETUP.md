# Firebase Cloud Function Setup for OTP Email Sending

## Overview
To send actual emails (not just console logs), you need to set up a Firebase Cloud Function that listens to Firestore changes and sends emails.

## Option 1: Using Firebase Extensions (EASIEST)

### Step 1: Install Trigger Email Extension
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your **act6-801b3** project
3. Go to **Build** → **Extensions**
4. Search for **"Trigger Email"** by Google Cloud
5. Click **Install** and follow the setup:
   - Configure your SMTP service (Gmail, SendGrid, etc.)
   - For Gmail: Use an [App Password](https://support.google.com/accounts/answer/185833) (not your regular password)
   - Set email sender address

### Step 2: Configure Email Template
The extension will automatically send emails when documents are created in your specified collection.

**No code changes needed!** The OTP will be sent automatically.

---

## Option 2: Using SendGrid (RECOMMENDED)

### Step 1: Create SendGrid Account
1. Go to [SendGrid.com](https://sendgrid.com/)
2. Sign up for free account
3. Get your **API Key** from Settings → API Keys

### Step 2: Create Cloud Function
Create a file `functions/src/index.ts`:

```typescript
import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import * as sgMail from "@sendgrid/mail";

admin.initializeApp();
sgMail.setApiKey(process.env.SENDGRID_API_KEY!);

exports.sendOtpEmail = functions.firestore
  .document("otp_verification/{docId}")
  .onCreate(async (snap) => {
    const data = snap.data();
    const { email, otp } = data;

    const msg = {
      to: email,
      from: "your-email@gmail.com",
      subject: "Your OTP Code",
      html: `
        <h2>Your OTP Code</h2>
        <p>Your One-Time Password is:</p>
        <h1>${otp}</h1>
        <p>This code expires in 10 minutes.</p>
        <p>Do not share this code with anyone.</p>
      `,
    };

    try {
      await sgMail.send(msg);
      console.log("Email sent to:", email);
    } catch (error) {
      console.error("Error sending email:", error);
    }
  });
```

### Step 3: Deploy Function
```bash
cd functions
npm install
firebase deploy --only functions
```

---

## Option 3: Using Gmail API

### Step 1: Enable Gmail API
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your Firebase project
3. Search for **Gmail API** → Enable it
4. Create Service Account → Generate JSON key

### Step 2: Create Cloud Function
```typescript
import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import { google } from "googleapis";
import * as nodemailer from "nodemailer";

admin.initializeApp();

const serviceAccount = require("./service-account-key.json");

exports.sendOtpEmail = functions.firestore
  .document("otp_verification/{docId}")
  .onCreate(async (snap) => {
    const { email, otp } = snap.data();

    const auth = new google.auth.GoogleAuth({
      credentials: serviceAccount,
      scopes: ["https://www.googleapis.com/auth/gmail.send"],
    });

    const transporter = nodemailer.createTransport({
      service: "gmail",
      auth: { xoauth2: auth },
    });

    const mailOptions = {
      from: "your-email@gmail.com",
      to: email,
      subject: "Your OTP Code",
      html: `<h1>OTP: ${otp}</h1><p>Expires in 10 minutes</p>`,
    };

    try {
      await transporter.sendMail(mailOptions);
      console.log("Email sent to:", email);
    } catch (error) {
      console.error("Error:", error);
    }
  });
```

---

## Testing Before Setup

While you set up email sending:

1. **Sign in with Google** on your app
2. OTP is printed to **Debug Console** in VS Code
3. Copy the OTP from console
4. Paste it in the app verification screen
5. Login successful! ✅

Once you complete the setup above, actual emails will be sent to Gmail automatically.

---

## Quick Checklist
- [ ] Firebase Extension installed (Option 1) OR
- [ ] SendGrid API key obtained (Option 2) OR
- [ ] Gmail API enabled & service account created (Option 3)
- [ ] Cloud Function deployed
- [ ] Test by signing in with Google

**Questions?** Check Firebase docs: https://firebase.google.com/docs/extensions/official/firestore-send-email
