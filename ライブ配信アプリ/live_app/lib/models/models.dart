class User {
  User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.birthDate,
    required this.favoriteGames,
    required this.createdAt,
    required this.ageVerified,
    this.isPremium = false,
    this.premiumUntil,
    this.plan = 'free',
    this.pointsBalance = 0,
  });

  final String id;
  final String email;
  final String displayName;
  final String birthDate;
  final List<String> favoriteGames;
  final String createdAt;
  final bool ageVerified;
  final bool isPremium;
  final String? premiumUntil;
  final String plan;
  final int pointsBalance;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      birthDate: json['birthDate'] as String,
      favoriteGames: (json['favoriteGames'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      createdAt: json['createdAt'] as String,
      ageVerified: json['ageVerified'] as bool? ?? true,
      isPremium: json['isPremium'] as bool? ?? false,
      premiumUntil: json['premiumUntil'] as String?,
      plan: json['plan'] as String? ?? 'free',
      pointsBalance: json['pointsBalance'] as int? ?? 0,
    );
  }
}

class LiveStream {
  LiveStream({
    required this.id,
    required this.hostId,
    required this.hostDisplayName,
    required this.title,
    required this.status,
    required this.createdAt,
    this.endedAt,
  });

  final String id;
  final String hostId;
  final String hostDisplayName;
  final String title;
  final String status;
  final String createdAt;
  final String? endedAt;

  bool get isLive => status == 'live';

  factory LiveStream.fromJson(Map<String, dynamic> json) {
    return LiveStream(
      id: json['id'] as String,
      hostId: json['hostId'] as String,
      hostDisplayName: json['hostDisplayName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'ended',
      createdAt: json['createdAt'] as String? ?? '',
      endedAt: json['endedAt'] as String?,
    );
  }
}

class LiveCredentials {
  LiveCredentials({
    required this.url,
    required this.token,
    required this.roomName,
    required this.identity,
    required this.role,
    required this.stream,
  });

  final String url;
  final String token;
  final String roomName;
  final String identity;
  final String role;
  final LiveStream stream;

  bool get isHost => role == 'host';

  factory LiveCredentials.fromJson(Map<String, dynamic> json) {
    return LiveCredentials(
      url: json['url'] as String,
      token: json['token'] as String,
      roomName: json['roomName'] as String,
      identity: json['identity'] as String? ?? '',
      role: json['role'] as String? ?? 'viewer',
      stream: LiveStream.fromJson(json['stream'] as Map<String, dynamic>),
    );
  }
}

class LiveChatMessage {
  LiveChatMessage({
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.at,
  });

  final String senderId;
  final String senderName;
  final String text;
  final DateTime at;
}

class ReactionBurst {
  ReactionBurst({
    required this.emoji,
    required this.senderName,
    required this.at,
  });

  final String emoji;
  final String senderName;
  final DateTime at;
}
