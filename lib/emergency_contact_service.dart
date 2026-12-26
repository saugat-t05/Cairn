import 'package:cairn/model/emergency_contact.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Saves and loads the signed-in user's emergency contacts.
/// Firestore: users/{uid}/emergencyContacts/{contactId}
class EmergencyContactService {
  static CollectionReference<Map<String, dynamic>> get _contacts =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .collection('emergencyContacts');

  /// All contacts, oldest first. Updates by itself when one changes.
  static Stream<List<EmergencyContact>> watch() => _contacts
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => [
      for (final doc in snapshot.docs)
        EmergencyContact.fromMap(doc.id, doc.data()),
    ],
  );

  static Future<void> add(EmergencyContact contact) => _contacts.add({
    ...contact.toMap(),
    'createdAt': FieldValue.serverTimestamp(),
  });

  static Future<void> delete(String id) => _contacts.doc(id).delete();
}