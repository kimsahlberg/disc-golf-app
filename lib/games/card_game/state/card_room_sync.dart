import 'package:firebase_auth/firebase_auth.dart';
import '../../../multiplayer/firebase_room_service.dart';
import '../../../multiplayer/room_models.dart';

class CardRoomSync {
  final String roomCode;
  final bool isHost;
  final FirebaseRoomService _service = FirebaseRoomService();

  CardRoomSync({required this.roomCode, required this.isHost});

  String get myUid => FirebaseAuth.instance.currentUser!.uid;

  Stream<List<RoomMember>> get members => _service.membersStream(roomCode);

  Stream<Map<String, dynamic>> get gameStateUpdates => _service
      .gameStateStream(roomCode)
      .where((snap) => snap.data() != null)
      .map((snap) => snap.data()!);

  Stream<Map<String, dynamic>> get intents async* {
    await for (final snap in _service.intentsStream(roomCode)) {
      for (final doc in snap.docs) {
        final data = doc.data();
        await _service.deleteIntent(roomCode, doc.id);
        yield data;
      }
    }
  }

  void publish(Map<String, dynamic> data) {
    _service.publishGameState(roomCode, data);
  }

  void sendPlayCardIntent(
      {required String cardId, String? targetId, int? playIndex}) {
    _service.sendIntent(roomCode, myUid, {
      'type': 'card_play',
      'cardId': cardId,
      'targetId': targetId,
      if (playIndex != null) 'playIndex': playIndex,
    });
  }

  void sendReadyIntent(bool ready) {
    _service
        .sendIntent(roomCode, myUid, {'type': 'card_ready', 'ready': ready});
  }

  void sendFinishHoleIntent() {
    _service.sendIntent(roomCode, myUid, {'type': 'card_finish_hole'});
  }

  void sendThrowSpinIntent(String result) {
    _service.sendIntent(
        roomCode, myUid, {'type': 'card_throw_spin', 'result': result});
  }

  void sendUncuffRequestIntent() {
    _service.sendIntent(roomCode, myUid, {'type': 'card_uncuff_request'});
  }

  void sendPickCardIntent(String cardId) {
    _service.sendIntent(
        roomCode, myUid, {'type': 'card_pick_card', 'cardId': cardId});
  }

  void sendChallengeClaimIntent(String challengeId) {
    _service.sendIntent(roomCode, myUid,
        {'type': 'card_challenge_claim', 'challengeId': challengeId});
  }
}
