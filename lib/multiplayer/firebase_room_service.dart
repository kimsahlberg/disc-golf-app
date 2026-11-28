import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'room_models.dart';

const _roomCodeChars = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

class FirebaseRoomService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');

  String _generateCode() {
    final rand = Random();
    return List.generate(
      6,
      (_) => _roomCodeChars[rand.nextInt(_roomCodeChars.length)],
    ).join();
  }

  Future<String> createRoom({
    required String gameType,
    required String hostUid,
    required String hostDisplayName,
  }) async {
    String code = _generateCode();
    for (int attempt = 0; attempt < 5; attempt++) {
      final existing = await _rooms.doc(code).get();
      if (!existing.exists) break;
      code = _generateCode();
    }

    await _rooms.doc(code).set({
      'gameType': gameType,
      'hostUid': hostUid,
      'status': 'lobby',
      'createdAt': FieldValue.serverTimestamp(),
      'roomCode': code,
    });

    await _rooms.doc(code).collection('members').doc(hostUid).set(
        RoomMember(uid: hostUid, displayName: hostDisplayName, isHost: true)
            .toMap());

    return code;
  }

  Future<void> joinRoom({
    required String code,
    required String uid,
    required String displayName,
  }) async {
    final roomDoc = await _rooms.doc(code).get();
    if (!roomDoc.exists) {
      throw Exception('Room "$code" not found.');
    }
    await _rooms.doc(code).collection('members').doc(uid).set(
        RoomMember(uid: uid, displayName: displayName, isHost: false).toMap());
  }

  Future<void> startGame(String code) =>
      _rooms.doc(code).update({'status': 'started'});

  Future<void> closeRoom(String code) =>
      _rooms.doc(code).update({'status': 'closed'});

  Future<DocumentSnapshot<Map<String, dynamic>>> getRoom(String code) =>
      _rooms.doc(code).get();

  Stream<DocumentSnapshot<Map<String, dynamic>>> roomStream(String code) =>
      _rooms.doc(code).snapshots();

  Stream<List<RoomMember>> membersStream(String code) => _rooms
      .doc(code)
      .collection('members')
      .orderBy('joinedAt')
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => RoomMember.fromMap(d.data())).toList());

  Stream<DocumentSnapshot<Map<String, dynamic>>> gameStateStream(String code) =>
      _rooms.doc(code).collection('gameState').doc('current').snapshots();

  Future<void> publishGameState(String code, Map<String, dynamic> data) =>
      _rooms.doc(code).collection('gameState').doc('current').set(data);

  Future<void> sendIntent(
          String code, String byUid, Map<String, dynamic> data) =>
      _rooms.doc(code).collection('intents').add({
        ...data,
        'byUid': byUid,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<QuerySnapshot<Map<String, dynamic>>> intentsStream(String code) =>
      _rooms.doc(code).collection('intents').orderBy('createdAt').snapshots();

  Future<void> deleteIntent(String code, String intentId) =>
      _rooms.doc(code).collection('intents').doc(intentId).delete();
}
