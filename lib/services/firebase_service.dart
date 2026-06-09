import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream of users from Firestore
  Stream<QuerySnapshot> getUsersStream() {
    return _firestore.collection('users').orderBy('createdAt', descending: true).snapshots();
  }

  // Future of users from Firestore
  Future<QuerySnapshot> getUsersOnce() {
    return _firestore.collection('users').orderBy('createdAt', descending: true).get();
  }

  // Seed sample users from the screenshot into Firestore
  Future<void> seedSampleUsers() async {
    final List<Map<String, dynamic>> sampleUsers = [
      {
        'uid': 'Y8HRQ8PdQ7OphKMG5snfml72H2',
        'email': 'van326873@gmail.com',
        'provider': 'password',
        'createdAt': Timestamp.fromDate(DateTime(2026, 5, 22, 10, 30)),
        'lastSignedIn': Timestamp.fromDate(DateTime(2026, 5, 22, 10, 30)),
        'name': 'Van',
        'phone': '9876543210',
      },
      {
        'uid': '1WigPXJhwMQesXHEr28nV4w1G3',
        'email': 'risalhere07@gmail.com',
        'provider': 'password',
        'createdAt': Timestamp.fromDate(DateTime(2026, 5, 21, 14, 15)),
        'lastSignedIn': Timestamp.fromDate(DateTime(2026, 5, 21, 14, 15)),
        'name': 'Risal',
        'phone': '8765432109',
      },
      {
        'uid': 'lJx2B7MLWqWiTaYMMUDtEl3H2',
        'email': 'yasinseemab01@gmail.com',
        'provider': 'password',
        'createdAt': Timestamp.fromDate(DateTime(2026, 5, 21, 09, 45)),
        'lastSignedIn': Timestamp.fromDate(DateTime(2026, 6, 9, 16, 20)),
        'name': 'Yasin Seemab',
        'phone': '7654321098',
      },
      {
        'uid': 'K1UjOitJQpPHo8lo56Znc54pXvD3',
        'email': '002akashakz@gmail.com',
        'provider': 'password',
        'createdAt': Timestamp.fromDate(DateTime(2026, 6, 9, 18, 31, 4)),
        'lastSignedIn': Timestamp.fromDate(DateTime(2026, 6, 9, 18, 31, 4)),
        'name': 'Akash',
        'phone': '7025522432',
      },
    ];

    final WriteBatch batch = _firestore.batch();
    for (var user in sampleUsers) {
      final docRef = _firestore.collection('users').doc(user['uid']);
      batch.set(docRef, user, SetOptions(merge: true));
    }
    await batch.commit();
  }

  // Delete a user from Firestore
  Future<void> deleteUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }
}
