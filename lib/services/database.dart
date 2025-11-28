import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final String? uid;
  DatabaseService({required this.uid});

  final CollectionReference adminCollection =
  FirebaseFirestore.instance.collection('museo_admin');

  Future updateUserData(String email, String password) async {
    print('Saving to Firestore: $email / $password');
    return await adminCollection.doc(uid).set({
      'email': email,
      'password': password,
    });
  }

  Stream<QuerySnapshot> get profiles {
    return adminCollection.snapshots();
  }
}
