import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Loads the signed-in user's phone number and department from Firestore.
///
/// [isMounted] is checked after the network call returns, so [setState] is
/// never called on a widget that was disposed while the read was running.
Future<void> fetchUserData(
    void Function(String, String) setState, bool Function() isMounted) async {
  try {
    String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) return;
    DocumentSnapshot<Map<String, dynamic>> userData =
        await FirebaseFirestore.instance.collection('users').doc(userId).get();

    if (!isMounted()) return;
    if (userData.exists) {
      Map<String, dynamic> data = userData.data() ?? {};
      String phoneNumber = data['Phone Number'] ?? 'Unknown';
      String department = data['Department'] ?? 'Unknown';

      // Update the state with the retrieved data
      setState(phoneNumber, department);
    }
  } catch (e) {
    debugPrint('Error fetching user data: $e');
  }
}
