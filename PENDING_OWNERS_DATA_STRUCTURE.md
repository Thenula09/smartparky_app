# Pending Owners & Space Owners Collections - Data Structure

## Overview
මේ document එකේ `pending_owners` සහ `space_owners` දෙකම collections වල data structure එක explain කරලා තියෙනවා.

**Data Flow:**
1. User registration → `pending_owners` (KYC not submitted)
2. KYC submission → `pending_owners` (status: "pending")
3. Admin approval → Data move to `space_owners` + Delete from `pending_owners`

---

## ACTUAL Space Owners Collection Structure

**⚠️ IMPORTANT:** දැනට database එකේ `space_owners` collection එකේ තියෙන actual structure:

```javascript
{
  // Fields from console logs (2025-11-20):
  "kycStatus": "approved",
  "address": "sdjknvjds jdnfviwn wn fjnwe",
  "registeredAt": Timestamp,
  "fullName": "hansa",
  "approvedAt": Timestamp,
  "uid": "JAphT1UpVfPD4pTB2acDGxMvQuy1",
  "phoneNumber": "+94771234567",
  "email": "hansa@gmail.com",
  "movedFromPending": true,
  
  // SLOT DATA (ROOT LEVEL) - Currently ALL 0
  "bikeSlots": 0,
  "carSlots": 0,
  "busSlots": 0,
  "threeWheelSlots": 0,
  "lorrySlots": 0,
  
  // KYC DATA OBJECTS
  "kycData": {
    // Contains images, documents, location, etc.
  },
  "kycStep1Data": {
    "completedAt": Timestamp,
    "livePhoto": "base64_string..."
  },
  "kycStep2Data": { /* Address info */ },
  "kycStep3Data": { /* NIC/Documents */ },
  "kycStep4Data": { /* Live photo verification */ }
}
```

---

## Expected Pending Owners Structure (Before Migration)

```javascript
{
  // ========================================
  // USER BASIC INFO (Registration - Step 1)
  // ========================================
  "uid": "JAphT1UpVfPD4pTB2acDGxMvQuy1",
  "fullName": "Space Owner Name",
  "email": "owner@example.com",
  "phoneNumber": "+94771234567",
  "address": "123 Main Street, Colombo",
  "createdAt": Timestamp,
  
  // ========================================
  // KYC STATUS
  // ========================================
  "kycStatus": "pending",           // Values: "not_started", "pending", "approved", "rejected"
  "status": "kyc_submitted",
  "updatedAt": Timestamp,
  "approvedAt": Timestamp,          // Set when admin approves
  
  // ========================================
  // SLOT DATA (From KYC Step 5)
  // Location: ROOT LEVEL
  // ========================================
  "bikeSlots": 10,                  // int - Number of bike parking slots
  "carSlots": 5,                    // int - Number of car parking slots
  "busSlots": 2,                    // int - Number of bus parking slots
  "threeWheelSlots": 0,             // int - Number of three-wheel parking slots
  "lorrySlots": 0,                  // int - Number of lorry parking slots
  
  // ========================================
  // KYC DATA (From KYC Step 5 Submission)
  // Location: NESTED in 'kycData' object
  // ========================================
  "kycData": {
    // Images - Base64 encoded strings
    "nicFrontImage": "data:image/jpeg;base64,/9j/4AAQ...",
    "livePhoto": "data:image/jpeg;base64,/9j/4AAQ...",
    "bankStatementImage": "data:image/jpeg;base64,/9j/4AAQ...",
    "ownershipProofImage": "data:image/jpeg;base64,/9j/4AAQ...",
    "spacePhoto": "data:image/jpeg;base64,/9j/4AAQ...",
    "additionalSpaceImages": [
      "data:image/jpeg;base64,/9j/4AAQ...",
      "data:image/jpeg;base64,/9j/4AAQ..."
    ],
    
    // Owner details (duplicated from root)
    "ownerName": "Space Owner Name",
    "ownerEmail": "owner@example.com",
    "ownerPhone": "+94771234567",
    
    // Space details
    "spaceType": "outdoor",           // or "indoor", "covered"
    "description": "Safe parking space near city center",
    
    // Vehicle slot details
    "vehicleSlotDetails": {
      "bike": "10 slots with security cameras",
      "car": "5 covered parking spots",
      "bus": "2 large vehicle spaces"
    },
    
    // Location
    "location": {
      "latitude": 6.9271,
      "longitude": 79.8612,
      "coordinates": GeoPoint(6.9271, 79.8612)
    },
    
    // Dimensions
    "dimensions": {
      "length": "100",
      "width": "50",
      "height": "20",
      "unit": "feet"
    },
    
    // Vehicle categories with slot IDs
    "vehicleCategories": {
      "bike": {
        "enabled": true,
        "count": 10,
        "available": 10,
        "booked": 0,
        "slotIds": [
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_BIKE_001",
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_BIKE_002",
          // ... up to count
        ]
      },
      "threeWheel": {
        "enabled": false,
        "count": 0,
        "available": 0,
        "booked": 0,
        "slotIds": []
      },
      "car": {
        "enabled": true,
        "count": 5,
        "available": 5,
        "booked": 0,
        "slotIds": [
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_CAR_001",
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_CAR_002",
          // ... up to count
        ]
      },
      "lorry": {
        "enabled": false,
        "count": 0,
        "available": 0,
        "booked": 0,
        "slotIds": []
      },
      "bus": {
        "enabled": true,
        "count": 2,
        "available": 2,
        "booked": 0,
        "slotIds": [
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_BUS_001",
          "JAphT1UpVfPD4pTB2acDGxMvQuy1_BUS_002"
        ]
      }
    },
    
    // Slot summary (duplicates root level slot data)
    "slotSummary": {
      "totalSlots": 17,
      "availableSlots": 17,
      "bookedSlots": 0,
      "bikeSlots": 10,
      "threeWheelSlots": 0,
      "carSlots": 5,
      "lorrySlots": 0,
      "busSlots": 2
    },
    
    // Allowed vehicle types (array)
    "allowedVehicleTypes": [
      "bike",
      "car",
      "bus"
    ]
  }
}
```

---

## Key Points

### 1. **Slot Data Locations**
Slot data තියෙන්නේ **දෙකම තැන්වල**:

**Location 1: Root Level** (Direct access - PREFERRED)
```javascript
{
  "bikeSlots": 10,
  "carSlots": 5,
  "busSlots": 2,
  "threeWheelSlots": 0,
  "lorrySlots": 0
}
```

**Location 2: Nested in kycData.slotSummary** (Detailed info)
```javascript
{
  "kycData": {
    "slotSummary": {
      "bikeSlots": 10,
      "carSlots": 5,
      "busSlots": 2,
      // ...
    }
  }
}
```

**Location 3: Nested in kycData.vehicleCategories** (With slot IDs)
```javascript
{
  "kycData": {
    "vehicleCategories": {
      "bike": {
        "count": 10,
        "slotIds": [...]
      }
    }
  }
}
```

### 2. **Data Types**
- `bikeSlots`, `carSlots`, `busSlots`: **int** (not String!)
- `kycStatus`: **String** - "not_started" | "pending" | "approved" | "rejected"
- Images: **String** (Base64 encoded with data URL prefix)
- `createdAt`, `updatedAt`, `approvedAt`: **Timestamp**

### 3. **Migration Requirements**
When admin approves (kycStatus changes to "approved"), **ALL** data should copy to `space_owners`:

**Must Copy:**
✅ All root level fields (uid, fullName, email, phoneNumber, address)
✅ All slot counts (bikeSlots, carSlots, busSlots, threeWheelSlots, lorrySlots)
✅ Complete kycData object (with all images in base64)
✅ kycStatus updated to "approved"
✅ Timestamps (createdAt, updatedAt, approvedAt)

---

## Code Reference

### Save Location (KYC Step 5)
File: `lib/space_owner_module/screens/kyc/kyc_step_five_screen.dart`

Lines 370-382:
```dart
await FirebaseFirestore.instance
    .collection('pending_owners')
    .doc(uid)
    .set({
  'kycData': kycData,              // Contains all KYC info + images
  'status': 'kyc_submitted',
  'kycStatus': 'pending',
  'updatedAt': FieldValue.serverTimestamp(),
}, SetOptions(merge: true));
```

Lines 283-289 (Root level slots):
```dart
'slotSummary': {
  'bikeSlots': widget.bikeCount,   // Saved as int
  'carSlots': widget.carCount,
  'busSlots': widget.busCount,
  // ...
}
```

### Read Location (Home Page)
File: `lib/space_owner_module/screens/owner_home_screen.dart`

Lines 197-223:
```dart
FirebaseFirestore.instance
    .collection('pending_owners')
    .doc(currentUser.uid)
    .snapshots()
    .listen((pendingSnapshot) {
  final data = pendingSnapshot.data();
  
  // Access slot data from root level
  final bikeSlots = data?['bikeSlots'] ?? 0;
  final carSlots = data?['carSlots'] ?? 0;
  final busSlots = data?['busSlots'] ?? 0;
});
```

---

## Admin Approval Process

1. **Admin changes kycStatus** from "pending" to "approved" in Firebase Console or Admin Panel
2. **Auto-migration triggers** in `owner_home_screen.dart` (lines 225-340)
3. **All data copies** from `pending_owners/{uid}` to `space_owners/{uid}`
4. **Document deletes** from `pending_owners`
5. **Notification created** for space owner

---

## Testing

### Method 1: Check Data in Firebase Console
```
1. Go to: https://console.firebase.google.com/project/smartparky-8bb04/firestore
2. Click: "pending_owners" collection
3. Select: your user document (e.g., JAphT1UpVfPD4pTB2acDGxMvQuy1)
4. Check ALL fields and their types:
   
   ROOT LEVEL:
   ✓ uid: string
   ✓ fullName: string
   ✓ email: string
   ✓ phoneNumber: string
   ✓ address: string
   ✓ kycStatus: string ("pending", "approved", "rejected")
   ✓ bikeSlots: number (e.g., 10)
   ✓ carSlots: number (e.g., 5)
   ✓ busSlots: number (e.g., 2)
   ✓ threeWheelSlots: number
   ✓ lorrySlots: number
   ✓ createdAt: timestamp
   ✓ updatedAt: timestamp
   
   NESTED OBJECTS:
   ✓ kycData: map
     └─ Contains all images, location, dimensions, etc.
   
5. Take a screenshot and compare with this document
```

### Method 2: Check Console Logs from Running App

### Console Log Output:
Run app and check logs for:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📦 FULL PENDING_OWNERS DATA STRUCTURE:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
All Keys: [uid, fullName, email, bikeSlots, kycData, ...]

--- SLOT DATA (Root Level) ---
bikeSlots: 10 (Type: int)
carSlots: 5 (Type: int)
busSlots: 2 (Type: int)
```

---

## Common Issues

### Issue 1: Slots showing 0
**Cause:** Data not saved in root level during KYC submission
**Solution:** Check `kyc_step_five_screen.dart` line 283-289

### Issue 2: Data not copying on approval
**Cause:** Auto-migration not reading all data locations
**Solution:** Check `owner_home_screen.dart` lines 225-340 for complete data copy

### Issue 3: Images not displaying
**Cause:** Base64 data not properly saved or loaded
**Solution:** Check kycData.livePhoto field contains "data:image/jpeg;base64,..." prefix

---

**Last Updated:** November 20, 2025
**Status:** ✅ Documented & Verified
