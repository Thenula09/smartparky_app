# Sample Space Owner Data for Testing

## Firebase Console Setup

### 1. Navigate to Firestore Database
Go to: https://console.firebase.google.com/project/smartparky-8bb04/firestore

### 2. Create Test Data in `space_owners` collection

Add a document with ID: `JAphT1UpVfPD4pTB2acDGxMvQuy1`

```json
{
  "fullName": "Test Space Owner",
  "email": "test@example.com",
  "phoneNumber": "+94771234567",
  "address": "123 Test Street, Colombo",
  "bikeSlots": 5,
  "carSlots": 10,
  "busSlots": 3,
  "kycStatus": "approved",
  "approvedAt": "2025-11-20T10:00:00Z",
  "registeredAt": "2025-11-15T10:00:00Z",
  "createdAt": "2025-11-15T10:00:00Z",
  "kycData": {
    "livePhoto": "BASE64_IMAGE_STRING_HERE"
  }
}
```

### 3. Field Descriptions

- **fullName**: Owner's full name
- **email**: Owner's email address
- **phoneNumber**: Owner's contact number
- **address**: Owner's business address
- **bikeSlots**: Number of bike parking slots (integer)
- **carSlots**: Number of car parking slots (integer)
- **busSlots**: Number of bus parking slots (integer)
- **kycStatus**: Must be "approved" for approved users
- **approvedAt**: Timestamp when admin approved
- **registeredAt**: Initial registration timestamp
- **kycData.livePhoto**: Base64 encoded profile photo

### 4. Quick Test Steps

1. Add the document in Firebase Console
2. Open the app
3. Login with the test user
4. Check:
   - Profile page shows name, email, phone, address, photo
   - Home screen shows total spaces (18 in this case)
   - My Spaces page shows bike (5), car (10), bus (3) slots

---

## Alternative: Use existing pending_owners data

If user is already in `pending_owners`, just add the slot fields:

```json
{
  "bikeSlots": 5,
  "carSlots": 10,
  "busSlots": 3
}
```

Then admin can approve through Firebase Console by setting:
```json
{
  "kycStatus": "approved"
}
```

The app will automatically move data from pending_owners to space_owners.
