# 🆔 Get Your Space Owner User ID

## Method 1: From App (Easiest)

Add this debug code temporarily to `owner_home_screen.dart`:

```dart
@override
void initState() {
  super.initState();
  final userId = FirebaseAuth.instance.currentUser?.uid;
  print('🔥 YOUR USER ID: $userId');
  print('📝 Copy this for test data!');
}
```

Run the app and check the debug console.

## Method 2: From Firebase Console

1. Go to: https://console.firebase.google.com
2. Authentication → Users tab
3. Find your email and copy the User UID

## Creating Test Booking

Once you have your UID, create test booking in Firestore:

**Collection:** `driver_bookings`

**Document ID:** Auto-generate or use: `TEST_BOOKING_001`

**Fields:**
```javascript
{
  "bookingId": "TEST_BOOKING_001",
  "driverId": "test_driver_123",
  "driverName": "Test Driver Name",
  "driverPhone": "0771234567",
  "slotId": "YOUR_USER_ID_A1",  // ⚠️ Replace YOUR_USER_ID with actual UID
  "vehicleType": "car",
  "vehicleNumber": "WP-1234",
  "status": "accepted",
  "paymentStatus": "done",
  "amount": 100.0,
  "duration": 2,
  "bookingTime": [Current Timestamp],
  "createdAt": [Current Timestamp],
  "acceptedAt": [Current Timestamp]
}
```

## Test Scenarios

### Test 1: Active/Back Buttons
- Set `paymentStatus`: "done"
- Set `status`: "accepted"
- Go to My Bookings → Should see Active/Back buttons

### Test 2: Timer Activation
- Click "Active" button
- Check Firestore: `space_owner_bookings` collection should have new document
- Go to "Now" tab → Should see timer running

### Test 3: Reject Booking
- Click "Back" button
- Check Firestore: `paymentStatus` should revert to "hold_placed"
- Status should be "rejected"

## Quick Firebase Console Links

- Firestore: https://console.firebase.google.com/project/_/firestore
- Authentication: https://console.firebase.google.com/project/_/authentication/users
- Rules: https://console.firebase.google.com/project/_/firestore/rules
