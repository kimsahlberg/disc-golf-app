import 'package:firebase_auth/firebase_auth.dart';
import '../../../multiplayer/firebase_room_service.dart';
import '../../../multiplayer/room_models.dart';

class WheelRoomSync {
  final String roomCode;
  final bool isHost;
  final FirebaseRoomService _service = FirebaseRoomService();

  WheelRoomSync({required this.roomCode, required this.isHost});

  String get myUid => FirebaseAuth.instance.currentUser!.uid;

  Stream<List<RoomMember>> get members => _service.membersStream(roomCode);

  Stream<Map<String, dynamic>> get gameStateUpdates => _service
      .gameStateStream(roomCode)
      .where((snap) => snap.data() != null)
      .map((snap) => snap.data()!);

  Stream<String> get spinIntents async* {
    await for (final snap in _service.intentsStream(roomCode)) {
      for (final doc in snap.docs) {
        final data = doc.data();
        await _service.deleteIntent(roomCode, doc.id);
        if (data['type'] == 'spin') {
          yield data['byUid'] as String;
        }
      }
    }
  }

  void publish(Map<String, dynamic> data) {
    _service.publishGameState(roomCode, data);
  }

  void requestSpin() {
    _service.sendIntent(roomCode, myUid, {'type': 'spin'});
  }
}
