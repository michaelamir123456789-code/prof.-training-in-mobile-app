// firestore_service.dart - everything about Cloud Firestore (the database).
//
// How our data is organized (collections -> documents -> subcollections):
//
//   Users                      (collection)
//   └── <uid>                  (document: the Auth UID of the user)
//       ├── email, createdAt   (fields)
//       └── Items              (subcollection)
//           └── <auto id>      (document = one movie / series)
//               title, type, status, rating, progress, createdAt
//
// Remember: collection names are CASE-SENSITIVE ("Users" is not "users").
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/media_item.dart';

class FirestoreService {
  // The path: Users / <uid of the logged-in user> / Items
  static CollectionReference<Map<String, dynamic>> get _itemsRef {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection("Users")
        .doc(uid)
        .collection("Items");
  }

  // ---------------------------------------------------------- CREATE profile
  // .doc(uid).set(...) = we choose the document id (the Auth UID).
  // SetOptions(merge: true) = do not erase the other fields.
  static Future<void> createUserProfile(User user) async {
    await FirebaseFirestore.instance.collection("Users").doc(user.uid).set({
      "email": user.email,
      "createdAt": Timestamp.now(),
    }, SetOptions(merge: true));
  }

  // ---------------------------------------------------------- READ (realtime)
  // .snapshots() = a Stream: it sends the new list every time the data changes.
  // The newest titles come first (orderBy createdAt, descending).
  static Stream<QuerySnapshot<Map<String, dynamic>>> itemsStream() {
    return _itemsRef.orderBy("createdAt", descending: true).snapshots();
  }

  // ---------------------------------------------------------- CREATE
  // .add() = Firestore creates the document id for us.
  static Future<void> addItem(MediaItem item) async {
    Map<String, dynamic> data = item.toMap();
    data["createdAt"] = Timestamp.now();
    await _itemsRef.add(data);
  }

  // ---------------------------------------------------------- UPDATE
  // .update() changes only the listed fields.
  static Future<void> updateItem(String id, MediaItem item) async {
    await _itemsRef.doc(id).update(item.toMap());
  }

  // ---------------------------------------------------------- DELETE
  static Future<void> deleteItem(String id) async {
    await _itemsRef.doc(id).delete();
  }
}
