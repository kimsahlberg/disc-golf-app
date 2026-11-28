import 'package:cloud_firestore/cloud_firestore.dart';

class RoomMember {
  final String uid;
  final String displayName;
  final bool isHost;

  const RoomMember({
    required this.uid,
    required this.displayName,
    required this.isHost,
  });

  factory RoomMember.fromMap(Map<String, dynamic> map) => RoomMember(
        uid: map['uid'] as String,
        displayName: map['displayName'] as String? ?? '',
        isHost: map['isHost'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'isHost': isHost,
        'joinedAt': FieldValue.serverTimestamp(),
      };
}
