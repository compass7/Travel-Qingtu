/// Pure Dart domain models for authentication & user session (zero Flutter/Dio imports).
enum AuthStatus {
  unauthenticated,
  guest,
  authenticated;

  static AuthStatus fromWire(String? raw) {
    return switch (raw) {
      'authenticated' => AuthStatus.authenticated,
      'guest' => AuthStatus.guest,
      _ => AuthStatus.unauthenticated,
    };
  }
}

enum LoginMethod {
  none,
  guest,
  phone,
  wechat,
  apple;

  static LoginMethod fromWire(String? raw) {
    return switch (raw) {
      'phone' => LoginMethod.phone,
      'wechat' => LoginMethod.wechat,
      'apple' => LoginMethod.apple,
      'guest' => LoginMethod.guest,
      _ => LoginMethod.none,
    };
  }
}

class AuthSession {
  const AuthSession({
    this.status = AuthStatus.authenticated,
    this.method = LoginMethod.phone,
    this.userId,
    this.maskedAccount = '138****6620',
    this.nickname = '晴途旅行家',
    this.avatarPreset = 'bird',
  });

  const AuthSession.unauthenticated()
      : status = AuthStatus.unauthenticated,
        method = LoginMethod.none,
        userId = null,
        maskedAccount = null,
        nickname = '晴途游客',
        avatarPreset = 'bird';

  const AuthSession.guest({
    this.userId,
    this.nickname = '晴途游客',
    this.avatarPreset = 'bird',
  })  : status = AuthStatus.guest,
        method = LoginMethod.guest,
        maskedAccount = null;

  final AuthStatus status;
  final LoginMethod method;
  final String? userId;
  final String? maskedAccount;
  final String nickname;
  final String avatarPreset;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isGuest => status == AuthStatus.guest;
  bool get hasSession => status != AuthStatus.unauthenticated;

  AuthSession copyWith({
    AuthStatus? status,
    LoginMethod? method,
    String? userId,
    String? maskedAccount,
    String? nickname,
    String? avatarPreset,
  }) {
    return AuthSession(
      status: status ?? this.status,
      method: method ?? this.method,
      userId: userId ?? this.userId,
      maskedAccount: maskedAccount ?? this.maskedAccount,
      nickname: nickname ?? this.nickname,
      avatarPreset: avatarPreset ?? this.avatarPreset,
    );
  }
}

/// Validates a mainland China 11-digit mobile number.
bool isValidChinaPhone(String raw) => RegExp(r'^1[3-9]\d{9}$').hasMatch(raw.trim());

/// Masks a mainland China phone number (e.g. 13800136620 -> 138****6620).
String maskPhoneNumber(String phone) {
  final trimmed = phone.trim();
  if (trimmed.length != 11) return trimmed;
  return '${trimmed.substring(0, 3)}****${trimmed.substring(7)}';
}
