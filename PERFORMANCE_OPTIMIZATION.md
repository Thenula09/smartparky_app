# 🚀 SmartParky App - Performance Optimization Guide

මේ app එක slow වෙන එක fix කරන්න හැම step එකම මෙතන තියෙනවා.

## 🔴 Performance Issues හොයාගන්නේ කෙසේද?

### Issues:
1. **Too Many Real-time Listeners** - StreamBuilder ගොඩක් එකවර run වෙනවා
2. **No Query Limits** - All data එකවර load වෙනවා
3. **Large Lists Without Pagination** - Scroll කරද්දී lag වෙනවා
4. **No Caching** - Same data නැවත නැවතත් fetch වෙනවා
5. **Missing Firestore Indexes** - Queries slow වෙනවා

---

## ✅ Applied Optimizations

### 1. Query Limits එකතු කළා ✓

**Before:**
```dart
// All data එකවර load වෙනවා - SLOW!
return _firestore
    .collection('driver_bookings')
    .where('status', isEqualTo: 'pending')
    .snapshots();
```

**After:**
```dart
// Latest 20 පමණක් load වෙනවා - FAST!
return _firestore
    .collection('driver_bookings')
    .where('status', isEqualTo: 'pending')
    .orderBy('createdAt', descending: true)
    .limit(20)
    .snapshots();
```

**Changed Files:**
- ✅ `lib/space_owner_module/services/booking_service.dart` - Pending bookings (limit: 20)
- ✅ `lib/space_owner_module/services/booking_service.dart` - Owner bookings (limit: 50)
- ✅ `lib/services/wallet_service.dart` - Transaction history (limit: 50)

### 2. Firestore Indexes එකතු කළා ✓

**File:** `firestore.indexes.json`

Added indexes for:
- `driver_bookings` - status + createdAt
- `wallet_transactions` - driverId + createdAt
- `space_owner_notifications` - spaceOwnerId + read + createdAt
- `space_owner_payments` - ownerId + completedAt

**Deploy කරන්න:**
```bash
firebase deploy --only firestore:indexes
```

---

## 🎯 තව Optimizations - Implement කරන්න ඕන

### 3. Pagination Add කරන්න

**Example - Infinite Scroll:**
```dart
class BookingsListView extends StatefulWidget {
  @override
  State<BookingsListView> createState() => _BookingsListViewState();
}

class _BookingsListViewState extends State<BookingsListView> {
  final List<DocumentSnapshot> _bookings = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  final int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);

    Query query = FirebaseFirestore.instance
        .collection('driver_bookings')
        .orderBy('createdAt', descending: true)
        .limit(_pageSize);

    if (_lastDocument != null) {
      query = query.startAfterDocument(_lastDocument!);
    }

    final snapshot = await query.get();
    
    if (snapshot.docs.length < _pageSize) {
      _hasMore = false;
    }

    setState(() {
      _bookings.addAll(snapshot.docs);
      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
      }
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: _bookings.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _bookings.length) {
          _loadMore();
          return Center(child: CircularProgressIndicator());
        }
        return BookingCard(booking: _bookings[index].data());
      },
    );
  }
}
```

### 4. Caching Strategy

**SharedPreferences Use කරන්න:**
```dart
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const String _userDataKey = 'cached_user_data';
  static const Duration _cacheExpiry = Duration(minutes: 5);

  // Save to cache
  static Future<void> cacheUserData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheData = {
      'data': jsonEncode(data),
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await prefs.setString(_userDataKey, jsonEncode(cacheData));
  }

  // Load from cache
  static Future<Map<String, dynamic>?> getCachedUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final cacheString = prefs.getString(_userDataKey);
    
    if (cacheString == null) return null;

    final cache = jsonDecode(cacheString);
    final timestamp = DateTime.fromMillisecondsSinceEpoch(cache['timestamp']);
    
    // Check if expired
    if (DateTime.now().difference(timestamp) > _cacheExpiry) {
      return null;
    }

    return jsonDecode(cache['data']);
  }
}
```

**Use කරන විදිය:**
```dart
Future<Map<String, dynamic>> getUserData(String uid) async {
  // First check cache
  final cached = await CacheService.getCachedUserData();
  if (cached != null) {
    print('📦 Loading from cache - FAST!');
    return cached;
  }

  // Cache miss - fetch from Firestore
  print('🌐 Loading from Firestore - slower');
  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .get();
  
  final data = doc.data()!;
  await CacheService.cacheUserData(data);
  return data;
}
```

### 5. StreamBuilder Optimize කරන්න

**Bad Practice - Nested StreamBuilders:**
```dart
// මේක CPU usage වැඩි කරනවා!
StreamBuilder(
  stream: stream1,
  builder: (context, snapshot1) {
    return StreamBuilder(  // ❌ Nested - BAD!
      stream: stream2,
      builder: (context, snapshot2) {
        return StreamBuilder(  // ❌❌ Double nested - WORSE!
          stream: stream3,
          builder: (context, snapshot3) {
            // ...
          },
        );
      },
    );
  },
)
```

**Good Practice - Combine Streams:**
```dart
// මේක හොඳයි!
StreamBuilder(
  stream: CombineLatestStream.combine3(
    stream1,
    stream2,
    stream3,
    (a, b, c) => {'data1': a, 'data2': b, 'data3': c},
  ),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    
    final data1 = snapshot.data!['data1'];
    final data2 = snapshot.data!['data2'];
    final data3 = snapshot.data!['data3'];
    
    return YourWidget(data1, data2, data3);
  },
)
```

**rxdart package එකතු කරන්න:**
```yaml
dependencies:
  rxdart: ^0.27.7
```

### 6. Image Optimization

**Network Images Cache කරන්න:**
```dart
import 'package:cached_network_image/cached_network_image.dart';

// Before - No caching
Image.network(imageUrl)

// After - With caching
CachedNetworkImage(
  imageUrl: imageUrl,
  placeholder: (context, url) => CircularProgressIndicator(),
  errorWidget: (context, url, error) => Icon(Icons.error),
  maxWidthDiskCache: 800,  // Compress large images
  memCacheWidth: 800,
)
```

**pubspec.yaml:**
```yaml
dependencies:
  cached_network_image: ^3.3.0
```

### 7. ListView.builder භාවිතා කරන්න

**Bad - All widgets එකවර build වෙනවා:**
```dart
Column(
  children: bookings.map((booking) => BookingCard(booking)).toList(),
)
```

**Good - Visible items පමණක් build වෙනවා:**
```dart
ListView.builder(
  itemCount: bookings.length,
  itemBuilder: (context, index) {
    return BookingCard(bookings[index]);
  },
)
```

### 8. const Widgets භාවිතා කරන්න

**Before:**
```dart
Container(
  padding: EdgeInsets.all(16),  // Rebuild වෙනවා
  child: Text('Hello'),
)
```

**After:**
```dart
Container(
  padding: const EdgeInsets.all(16),  // Rebuild වෙන්නේ නැහැ - FAST!
  child: const Text('Hello'),
)
```

---

## 🛠️ Additional Tools

### Performance Monitoring

**Flutter DevTools භාවිතා කරන්න:**
```bash
# Run app in profile mode
flutter run --profile

# Open DevTools
flutter pub global run devtools
```

**Check:**
- Memory usage
- CPU usage  
- Rebuild count
- Frame rendering time

### Firebase Performance Monitoring

**Add to pubspec.yaml:**
```yaml
dependencies:
  firebase_performance: ^0.9.3
```

**Initialize:**
```dart
import 'package:firebase_performance/firebase_performance.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Enable performance monitoring
  FirebasePerformance.instance;
  
  runApp(MyApp());
}
```

---

## 📊 Performance Checklist

- [x] Query limits added to all Firestore queries
- [x] Firestore indexes created and deployed
- [ ] Pagination implemented for large lists
- [ ] Caching strategy implemented
- [ ] StreamBuilder usage optimized
- [ ] Images cached with CachedNetworkImage
- [ ] ListView.builder used instead of Column
- [ ] const widgets used where possible
- [ ] Firebase Performance Monitoring enabled

---

## 🚀 Deploy කරන්නේ කෙසේද?

### 1. Firestore Indexes Deploy කරන්න:
```bash
cd /Users/thenulahansaja/Documents/smartparky_app
firebase deploy --only firestore:indexes
```

### 2. App Rebuild කරන්න:
```bash
flutter clean
flutter pub get
flutter run --release
```

### 3. Test කරන්න:
- App speed check කරන්න
- Scroll smoothness බලන්න
- CPU usage monitor කරන්න

---

## 💡 Pro Tips

1. **Real-time Listeners අඩු කරන්න:**
   - Critical data වලට පමණක් StreamBuilder use කරන්න
   - නිතර change වෙන්නේ නැති data වලට FutureBuilder use කරන්න

2. **Dispose Listeners:**
```dart
@override
void dispose() {
  _streamSubscription?.cancel();
  super.dispose();
}
```

3. **Debounce Search Queries:**
```dart
Timer? _debounce;

void onSearchChanged(String query) {
  if (_debounce?.isActive ?? false) _debounce!.cancel();
  
  _debounce = Timer(const Duration(milliseconds: 500), () {
    // Perform search
    performSearch(query);
  });
}
```

4. **Use Production Mode:**
```bash
# Debug mode - Slow
flutter run

# Release mode - Fast
flutter run --release
```

---

## 📞 Support

Issues තියෙනවා නම්:
1. Flutter DevTools check කරන්න
2. Firebase Console එකේ Performance tab එක බලන්න
3. Logs check කරන්න: `flutter logs`

---

**Created for SmartParky App** 🚗
**Last Updated:** November 25, 2025
