# Firestore Database Structure for Space Owner KYC Flow

## Collections Structure

### 1. `pending_owners` (Not Approved)
```
pending_owners/
  └── {uid}/
      ├── uid: string
      ├── email: string
      ├── fullName: string
      ├── phoneNumber: string
      ├── address: string
      ├── password: string (hashed locally)
      ├── kycData: {
      │   ├── step1: {...}
      │   ├── step2: {...}
      │   ├── step3: {...}
      │   ├── step4: {...}
      │   ├── step5: {...}
      │   └── submittedAt: timestamp
      │ }
      ├── status: "pending_kyc_submission" | "kyc_submitted" | "rejected"
      ├── createdAt: timestamp
      └── updatedAt: timestamp
```

### 2. `space_owners` (Verified/Approved)
```
space_owners/
  └── {uid}/
      ├── uid: string
      ├── email: string
      ├── fullName: string
      ├── phoneNumber: string
      ├── address: string
      ├── profileImageUrl: string (optional)
      ├── kycStatus: "approved"
      ├── kycData: {...}
      ├── verifiedAt: timestamp
      ├── verifiedBy: string (admin uid)
      ├── createdAt: timestamp
      └── updatedAt: timestamp
```

### 3. `kyc_notifications` (Notification Queue)
```
kyc_notifications/
  └── {notificationId}/
      ├── ownerUid: string
      ├── type: "kyc_submitted" | "kyc_approved" | "kyc_rejected"
      ├── title: string
      ├── message: string
      ├── read: boolean
      ├── autoDelete: boolean
      ├── deletesAt: timestamp (for 1-minute auto-delete)
      └── createdAt: timestamp
```

## Flow

1. **Registration** → Save to device (SharedPreferences)
   - No Firebase Auth verification needed
   - Store: email, password(hashed), fullName, phoneNumber, address

2. **KYC Submission** → Save to `pending_owners`
   - After all 5 steps completed
   - Status: "kyc_submitted"
   - Notification to admin

3. **Admin Verification** → Move to `space_owners`
   - Admin approves KYC
   - Move data from `pending_owners` to `space_owners`
   - Create Firebase Auth account
   - Send notification to user

4. **User Notification** → 1-minute auto-dismiss
   - Create notification in `kyc_notifications`
   - Auto-delete after 1 minute
   - Show success message

5. **Profile Display** → Read-only verified badge
   - Show verification status
   - Display verified icon
   - Show approval date
