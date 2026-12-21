// firestore_service.dart - everything about Cloud Firestore (the database).
//
// How our data is organized (collections -> documents -> subcollections):
//
//   Users                      (collection)
//   └── <uid>                  (document: the Auth UID of the user)
//       ├── email, username, createdAt   (fields)
//       └── Items              (subcollection)
//           └── <auto id>      (document = one movie / series)
//               title, type, status, rating, progress, createdAt
//
//   Usernames                  (collection) - makes usernames UNIQUE
//   └── <username>             (document id = the username in lowercase)
//       uid, createdAt         (who owns it)
//
// WHY a separate "Usernames" collection? A document id can exist only ONCE,
// so "Usernames/ahmed" can belong to only one person. To check if a username
// is free we just look if that document exists. To change a username we
// create the new document and delete the old one in ONE transaction.
//
// Remember: collection names are CASE-SENSITIVE ("Users" is not "users").
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/media_item.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // The path: Users / <uid of the logged-in user> / Items
  static CollectionReference<Map<String, dynamic>> get _itemsRef {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    return _db.collection("Users").doc(uid).collection("Items");
  }

  // The path: Users / <uid of the logged-in user>
  static DocumentReference<Map<String, dynamic>> get _profileRef {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    return _db.collection("Users").doc(uid);
  }

  // ---------------------------------------------------------- CREATE profile
  // .doc(uid).set(...) = we choose the document id (the Auth UID).
  // SetOptions(merge: true) = do not erase the other fields.
  static Future<void> createUserProfile(User user) async {
    await _db.collection("Users").doc(user.uid).set({
      "email": user.email,
      "createdAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------------------------------------------------- READ profile (realtime)
  // Emits a new snapshot every time the profile changes (example: username).
  static Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream() {
    return _profileRef.snapshots();
  }

  // After the user confirms a new email (link in the inbox) Firebase Auth
  // has the new email, but our Firestore copy is old. This fixes it.
  static Future<void> syncProfileEmail() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    DocumentReference<Map<String, dynamic>> ref =
        _db.collection("Users").doc(user.uid);
    DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();

    if (!snap.exists) {
      await createUserProfile(user);
      return;
    }
    if (snap.data()?["email"] != user.email) {
      await ref.set({"email": user.email}, SetOptions(merge: true));
    }
  }

  // ---------------------------------------------------------- USERNAMES
  static const int usernameMin = 3;
  static const int usernameMax = 20;

  // "  Ahmed_1 " -> "ahmed_1". Usernames are NOT case-sensitive, so
  // "Ahmed" and "ahmed" are the same username.
  static String normalizeUsername(String username) {
    return username.trim().toLowerCase();
  }

  // Returns an error message if the username is not allowed, or null if OK.
  static String? usernameFormatError(String username) {
    String name = normalizeUsername(username);
    if (name.isEmpty) return "Choose a username";
    if (name.length < usernameMin) {
      return "At least $usernameMin characters";
    }
    if (name.length > usernameMax) {
      return "At most $usernameMax characters";
    }
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(name)) {
      return "Only letters, numbers and _ are allowed";
    }
    return null;
  }

  // Is this username free? (does the document Usernames/<name> NOT exist?)
  static Future<bool> isUsernameAvailable(String username) async {
    String name = normalizeUsername(username);
    DocumentSnapshot<Map<String, dynamic>> snap =
        await _db.collection("Usernames").doc(name).get();
    return !snap.exists;
  }

  // Gives the logged-in user this username (first time OR a change).
  // Returns an error message, or null if it worked.
  //
  // A TRANSACTION makes these steps ONE unit (all happen or none happens),
  // and Firestore re-runs it if somebody else took the name in the meantime:
  //   1. read: is the new name still free?
  //   2. create Usernames/<new>
  //   3. delete Usernames/<old>  (the old name becomes free again)
  //   4. save the new name in Users/<uid>
  static Future<String?> setUsername(String username) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return "You are not logged in.";

    String name = normalizeUsername(username);
    String? formatError = usernameFormatError(name);
    if (formatError != null) return formatError;

    DocumentReference<Map<String, dynamic>> profileRef =
        _db.collection("Users").doc(user.uid);
    DocumentReference<Map<String, dynamic>> newRef =
        _db.collection("Usernames").doc(name);

    try {
      // The function inside returns an error message (or null = success).
      String? result = await _db.runTransaction<String?>((transaction) async {
        // All reads must come BEFORE the writes in a transaction.
        DocumentSnapshot<Map<String, dynamic>> profile =
            await transaction.get(profileRef);
        Object? oldName = profile.data()?["username"];
        if (oldName == name) return null; // nothing to change

        DocumentSnapshot<Map<String, dynamic>> existing =
            await transaction.get(newRef);
        if (existing.exists) return "That username is already taken.";

        transaction.set(newRef, {
          "uid": user.uid,
          "createdAt": FieldValue.serverTimestamp(),
        });
        if (oldName is String && oldName.isNotEmpty) {
          transaction.delete(_db.collection("Usernames").doc(oldName));
        }
        transaction.set(
          profileRef,
          {"username": name},
          SetOptions(merge: true),
        );
        return null;
      });
      return result;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return "Permission denied. Publish the new Firestore rules "
            "(firebase/firestore.rules).";
      }
      return "Could not save the username: ${e.message ?? e.code}";
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- DELETE all user data
  // Used by "Delete account". Removes every title, the username and the
  // profile. (The Auth account itself is deleted by AuthService.)
  static Future<void> deleteUserData() async {
    DocumentReference<Map<String, dynamic>> profileRef = _profileRef;

    // 1. Delete the titles in groups (a batch can hold at most 500 writes).
    while (true) {
      QuerySnapshot<Map<String, dynamic>> snap =
          await profileRef.collection("Items").limit(400).get();
      if (snap.docs.isEmpty) break;

      WriteBatch batch = _db.batch();
      for (var doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    // 2. Delete the username (so somebody else can use it) + the profile.
    DocumentSnapshot<Map<String, dynamic>> profile = await profileRef.get();
    Object? username = profile.data()?["username"];

    WriteBatch batch = _db.batch();
    if (username is String && username.isNotEmpty) {
      batch.delete(_db.collection("Usernames").doc(username));
    }
    batch.delete(profileRef);
    await batch.commit();
  }

  // ---------------------------------------------------------- READ (realtime)
  // .snapshots() = a Stream: it sends the new list every time the data changes.
  // The newest titles come first (orderBy createdAt, descending).
  static Stream<QuerySnapshot<Map<String, dynamic>>> itemsStream() {
    return _itemsRef.orderBy("createdAt", descending: true).snapshots();
  }

  // ---------------------------------------------------------- CREATE
  // .add() = Firestore creates the document id for us.
  // serverTimestamp() = the time is written by Google's server, so a wrong
  // clock on the phone cannot change the order of the list.
  static Future<void> addItem(MediaItem item) async {
    Map<String, dynamic> data = item.toMap();
    data["createdAt"] = FieldValue.serverTimestamp();
    await _itemsRef.add(data);
  }

  // ---------------------------------------------------------- RESTORE
  // "Undo" after a delete: write the same item back with the SAME id and the
  // SAME createdAt, so it returns to its old place in the list.
  static Future<void> restoreItem(MediaItem item) async {
    Map<String, dynamic> data = item.toMap();
    data["createdAt"] = item.createdAt == null
        ? FieldValue.serverTimestamp()
        : Timestamp.fromDate(item.createdAt!);
    await _itemsRef.doc(item.id).set(data);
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
