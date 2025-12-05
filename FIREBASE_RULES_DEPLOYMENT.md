# Firebase Security Rules Deployment Guide

## ප්‍රථම වරට Deploy කරන්නේ නම්:

### 1. Firebase CLI Install කරන්න
```bash
npm install -g firebase-tools
```

### 2. Firebase Login
```bash
firebase login
```

### 3. Firebase Project Initialize (ඔබගේ project එකට link කරන්න)
```bash
firebase init
```

තෝරන්න:
- ✅ Firestore
- ✅ Storage

Project select කරන්න: `smartparky-8bb04`

### 4. Rules Deploy කරන්න

**Firestore Rules:**
```bash
firebase deploy --only firestore:rules
```

**Storage Rules:**
```bash
firebase deploy --only storage
```

**දෙකම එකවර:**
```bash
firebase deploy --only firestore:rules,storage
```

---

## ⚠️ වැදගත්:

### Admin UIDs සකසන්න
Rules files වල `ADMIN_UID_1`, `ADMIN_UID_2` වෙනුවට ඔබගේ admin users ගේ actual Firebase UIDs දමන්න:

**firestore.rules:**
```javascript
// Line 106
allow read, write: if request.auth != null && 
                    request.auth.uid in ['YOUR_ADMIN_UID_HERE'];
```

**storage.rules:**
```javascript
// Line 71-75
allow read: if request.auth != null && 
             request.auth.uid in ['YOUR_ADMIN_UID_HERE'];
allow write: if request.auth != null && 
              request.auth.uid in ['YOUR_ADMIN_UID_HERE'];
```

---

## 📋 Security Rules සාරාංශය:

### Firestore Rules:
- ✅ Space Owners - තමන්ගේ data පමණක් read/write
- ✅ Drivers/Users - තමන්ගේ data පමණක් read/write
- ✅ Parking Spots - හැමෝටම read, owners පමණක් create/update/delete
- ✅ Bookings - drivers සහ owners වෙත අදාළ bookings පෙන්වනවා
- ✅ Payments - අදාළ parties වෙත පමණක් access
- ✅ Reviews - හැමෝටම read, තමන්ගේ reviews පමණක් edit/delete
- ✅ Notifications - තමන්ගේ notifications පමණක් access

### Storage Rules:
- ✅ Profile Images - හැමෝටම read, owner පමණක් write
- ✅ KYC Documents - owner පමණක් read/write (private)
- ✅ Space Images - හැමෝටම read, owner පමණක් write
- ✅ Payment Receipts - owner පමණක් access
- ✅ Vehicle Images - authenticated users වෙත read

---

## 🧪 Rules Test කරන්නේ කෙසේද:

Firebase Console එකෙන්:
1. Firestore Database → Rules → Simulator
2. Storage → Rules → Simulator

එහි test cases run කරලා verify කරන්න.

---

## 📝 Rules Update කරන්න ඕන වුනහොත්:

1. `firestore.rules` හෝ `storage.rules` file එක edit කරන්න
2. Deploy කරන්න:
```bash
firebase deploy --only firestore:rules,storage
```

---

## ⚡ Quick Commands:

```bash
# View current project
firebase projects:list

# Check deployed rules
firebase firestore:rules:get

# Validate rules before deploy
firebase deploy --only firestore:rules --dry-run
```

---

## 🔒 Production සඳහා:

Production එකට යන කලින්:
1. Admin UIDs update කරන්න
2. Test all rules thoroughly
3. Enable App Check for extra security
4. Monitor Firebase Console for unauthorized access attempts

---

Created for SmartParky App 🚗
