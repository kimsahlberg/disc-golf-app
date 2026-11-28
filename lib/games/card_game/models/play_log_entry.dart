class CardPlayLogEntry {
  final int hole;
  final String playerId;
  final String cardId;
  final String? targetId;

  final int? cancels;

  final int? reverses;

  bool cancelled;

  String? redirectedTo;

  String? get effectiveTargetId => redirectedTo ?? targetId;

  final List<String> discardedIds;
  final List<String> drawnIds;

  CardPlayLogEntry({
    required this.hole,
    required this.playerId,
    required this.cardId,
    this.targetId,
    this.cancels,
    this.reverses,
    this.cancelled = false,
    this.redirectedTo,
    List<String>? discardedIds,
    List<String>? drawnIds,
  })  : discardedIds = discardedIds ?? [],
        drawnIds = drawnIds ?? [];

  Map<String, dynamic> toJson() => {
        'hole': hole,
        'playerId': playerId,
        'cardId': cardId,
        if (targetId != null) 'targetId': targetId,
        if (cancels != null) 'cancels': cancels,
        if (reverses != null) 'reverses': reverses,
        if (cancelled) 'cancelled': true,
        if (redirectedTo != null) 'redirectedTo': redirectedTo,
        if (discardedIds.isNotEmpty) 'discardedIds': discardedIds,
        if (drawnIds.isNotEmpty) 'drawnIds': drawnIds,
      };

  factory CardPlayLogEntry.fromJson(Map<String, dynamic> json) =>
      CardPlayLogEntry(
        hole: json['hole'] as int,
        playerId: json['playerId'] as String,
        cardId: json['cardId'] as String,
        targetId: json['targetId'] as String?,
        cancels: json['cancels'] as int?,
        reverses: json['reverses'] as int?,
        cancelled: json['cancelled'] as bool? ?? false,
        redirectedTo: json['redirectedTo'] as String?,
        drawnIds:
            (json['drawnIds'] as List? ?? const []).cast<String>().toList(),
        discardedIds:
            (json['discardedIds'] as List? ?? const []).cast<String>().toList(),
      );
}
