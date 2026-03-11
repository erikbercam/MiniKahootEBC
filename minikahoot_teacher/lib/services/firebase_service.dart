import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class FirebaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;


  static Future<Map<String, dynamic>> createGame() async {

    int randomCode = Random().nextInt(900000) + 100000;

    DocumentReference docRef = await _db.collection('games').add({
      'code': randomCode,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
    });


    return {'id': docRef.id, 'code': randomCode};
  }

  // Stream para escuchar a los jugadores que se unen en tiempo real
  static Stream<QuerySnapshot> playersStream(String gameId) {
    return _db.collection('games').doc(gameId).collection('players').snapshots();
  }
}