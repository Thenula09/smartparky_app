# Firebase Storage Setup Guide

## Storage Rules

Firebase Console → Storage → Rules tab එකට යන්න:

```javascript
rules_version = '2';

service firebase.storage {
  match /b/{bucket}/o {
    
    // Profile images - only owner can upload/update their own
    match /profile_images/{userId}/{fileName} {
      allow read: if true; // Anyone can view profile images
      allow write: if request.auth != null && request.auth.uid == userId;
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
    
    // KYC documents - only owner can upload, admins can read
    match /kyc_documents/{userId}/{fileName} {
      // Only owner can upload their KYC docs
      allow write: if request.auth != null && request.auth.uid == userId;
      
      // Owner and admins can read (implement admin check in production)
      allow read: if request.auth != null && request.auth.uid == userId;
      
      // Only owner can delete
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
    
    // Parking space images (for future use)
    match /parking_spaces/{userId}/{fileName} {
      allow read: if true; // Anyone can view parking space images
      allow write: if request.auth != null && request.auth.uid == userId;
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Folder Structure

Firebase Storage එකේ මේ විදිහට folders organize වෙනවා:

```
Storage Root
├── profile_images/
│   └── {userId}/
│       ├── profile_1234567890.jpg
│       └── profile_9876543210.jpg
│
├── kyc_documents/
│   └── {userId}/
│       ├── nic_front_1234567890.jpg
│       └── nic_back_1234567890.jpg
│
└── parking_spaces/ (for future)
    └── {userId}/
        ├── space_1_1234567890.jpg
        └── space_2_1234567890.jpg
```

## Storage Limits

**Spark Plan (Free):**
- Storage: 5 GB
- Downloads: 1 GB/day
- Uploads: Limited

**Blaze Plan (Pay as you go):**
- Storage: $0.026 per GB/month
- Downloads: $0.12 per GB
- Uploads: $0.12 per GB

## Image Optimization Settings

App එකේ දැනටමත් image optimization හදලා තියෙනවා:

### Profile Images:
- Max Width: 800px
- Max Height: 800px
- Quality: 85%

### NIC Documents:
- Max Width: 1920px
- Max Height: 1080px
- Quality: 85%

## Usage Instructions

### 1. Enable Firebase Storage

Firebase Console එකේ:
1. Storage section එකට යන්න
2. "Get Started" click කරන්න
3. Security rules select කරන්න (above rules paste කරන්න)
4. Location select කරන්න (asia-south1 - Mumbai is closest to Sri Lanka)

### 2. Update Rules

Storage → Rules tab → Above rules paste කරන්න → Publish

### 3. Monitor Usage

Storage → Usage tab එකෙන්:
- Total storage used
- Files uploaded
- Bandwidth used
- Costs (if on Blaze plan)

## Security Best Practices

✅ **Implemented:**
- User-specific folders (කෙනෙක්ට තමන්ගේ files විතරක් access කරන්න පුළුවන්)
- File size validation (frontend level)
- Image quality optimization
- Unique filenames with timestamps

⚠️ **Future Improvements:**
- Add admin role check for KYC document access
- Implement file size limits in Storage Rules
- Add allowed file types validation
- Set up Cloud Functions to resize images
- Auto-delete old profile images when new one is uploaded

## Error Handling

App එකේ දැනටමත් error handling හදලා තියෙනවා:

```dart
try {
  final url = await storageService.uploadProfileImage(userId, imageFile);
  if (url == null) {
    throw Exception('Failed to upload image');
  }
} catch (e) {
  showErrorSnackBar('Upload failed: ${e.toString()}');
}
```

## Testing

### Upload Test:
1. Edit Profile screen එකට යන්න
2. Profile picture click කරන්න
3. Gallery එකෙන් image එකක් select කරන්න
4. "Save Changes" click කරන්න
5. Firebase Console → Storage එකේ check කරන්න

### KYC Upload Test:
1. KYC Submission screen එකට යන්න
2. NIC front & back images upload කරන්න
3. Bank details fill කරන්න
4. "Submit KYC" click කරන්න
5. Progress indicator එක පෙන්නන්න ඕනෙ
6. Firebase Storage එකේ files තියෙනවාද check කරන්න

## Performance Tips

1. **Image Compression:**
   - දැනටමත් 85% quality වලට compress කරනවා
   - තව අඩු quality අවශ්‍ය නම් `imageQuality` parameter එක change කරන්න

2. **Caching:**
   - Profile images automatically cache වෙනවා browser/app එකේ
   - NetworkImage widget එක automatic caching කරනවා

3. **Progress Indicators:**
   - KYC upload එකේ progress percentage display වෙනවා
   - User experience improve කරනවා

## Troubleshooting

**Upload එක fail වෙනවා නම්:**
1. Firebase Storage enabled ද check කරන්න
2. Storage Rules හරියට set වෙලාද check කරන්න
3. Internet connection එක stable ද බලන්න
4. Console logs check කරන්න (debugPrint messages)

**Permission denied error:**
1. User logged in ද verify කරන්න
2. Storage Rules යලි check කරන්න
3. User's UID එක file path එකට match වෙනවාද බලන්න

**File size too large:**
- දැනට size limits set කරලා නෑ Rules එකේ
- Future එකේ add කරන්න `request.resource.size < 5 * 1024 * 1024` (5MB limit)

## Done! ✅

දැන් ඔයාගේ app එකේ:
- ✅ Profile images upload කරන්න පුළුවන්
- ✅ NIC documents upload කරන්න පුළුවන්
- ✅ Progress indicators display වෙනවා
- ✅ Error handling හරියට work කරනවා
- ✅ Images optimize වෙලා upload වෙනවා
- ✅ Firebase Storage එකේ secure folders එකේ save වෙනවා

Just enable Firebase Storage in Console and set the rules! 🚀
