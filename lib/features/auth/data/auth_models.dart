import '../../../core/models/domain.dart';

/// `me` yanıtı (sarmalanmaz): kullanıcı + uygulama profili + (esnafsa) işletme özeti.
class AppSession {
  const AppSession({required this.user, required this.profile, this.business});

  final AppUser user;
  final AppProfile profile;
  final SessionBusiness? business;

  bool get isCustomer => profile.role.value == AppRole.customer;
  bool get isMerchant => profile.role.value == AppRole.merchant;
  bool get isBlocked => profile.status.value != AccountStatus.active;
  bool get isBanned => profile.status.value == AccountStatus.banned;

  factory AppSession.fromJson(Json j) => AppSession(
    user: AppUser.fromJson(asJsonOrNull(j['user']) ?? const {}),
    profile: AppProfile.fromJson(asJsonOrNull(j['app_profile']) ?? const {}),
    business: asJsonOrNull(j['business']) == null ? null : SessionBusiness.fromJson(asJsonOrNull(j['business'])!),
  );

  Json toJson() => {'user': user.toJson(), 'app_profile': profile.toJson(), 'business': business?.toJson()};
}

abstract final class AppRole {
  static const customer = 'customer';
  static const merchant = 'merchant';
}

abstract final class AccountStatus {
  static const active = 'active';
  static const suspended = 'suspended';
  static const banned = 'banned';
}

abstract final class BusinessStatus {
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const suspended = 'suspended';
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.emailVerified,
    this.avatarUrl,
  });
  final String id;
  final String name;
  final String email;
  final bool emailVerified;

  /// Profil fotoğrafının tam adresi; yoksa (ya da 1.0.0 backend'de alan yoksa) null.
  final String? avatarUrl;

  factory AppUser.fromJson(Json j) => AppUser(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    email: '${j['email'] ?? ''}',
    emailVerified: j['email_verified'] == true,
    avatarUrl: j['avatar_url'] is String && (j['avatar_url'] as String).isNotEmpty ? j['avatar_url'] as String : null,
  );

  Json toJson() => {'id': id, 'name': name, 'email': email, 'email_verified': emailVerified, 'avatar_url': avatarUrl};
}

class AppProfile {
  const AppProfile({required this.role, required this.status, this.suspendedReason, this.phone, this.noShowCount = 0});

  final LabeledValue role;
  final LabeledValue status;
  final String? suspendedReason;
  final String? phone;
  final int noShowCount;

  factory AppProfile.fromJson(Json j) => AppProfile(
    role: LabeledValue.fromJson(j['role']),
    status: LabeledValue.fromJson(j['status'] ?? AccountStatus.active),
    suspendedReason: j['suspended_reason'] as String?,
    phone: j['phone'] as String?,
    noShowCount: asInt(j['no_show_count']),
  );

  Json toJson() => {
    'role': role.toJson(),
    'status': status.toJson(),
    'suspended_reason': suspendedReason,
    'phone': phone,
    'no_show_count': noShowCount,
  };
}

class SessionBusiness {
  const SessionBusiness({
    required this.id,
    required this.displayName,
    required this.status,
    this.rejectionReason,
    this.logoUrl,
  });

  final String id;
  final String displayName;
  final LabeledValue status;
  final String? rejectionReason;
  final String? logoUrl;

  bool get isApproved => status.value == BusinessStatus.approved;

  factory SessionBusiness.fromJson(Json j) => SessionBusiness(
    id: '${j['id']}',
    displayName: '${j['display_name'] ?? ''}',
    status: LabeledValue.fromJson(j['status']),
    rejectionReason: j['rejection_reason'] as String?,
    logoUrl: j['logo_url'] as String?,
  );

  Json toJson() => {
    'id': id,
    'display_name': displayName,
    'status': status.toJson(),
    'rejection_reason': rejectionReason,
    'logo_url': logoUrl,
  };
}

/// `login` / `verify-email` yanıtı: token + oturum.
class AuthTokenResult {
  const AuthTokenResult({required this.token, required this.session, this.expiresAt});
  final String token;
  final AppSession session;
  final DateTime? expiresAt;

  factory AuthTokenResult.fromJson(Json j) => AuthTokenResult(
    token: '${j['token']}',
    expiresAt: asDateOrNull(j['expires_at']),
    session: AppSession.fromJson(j),
  );
}

/// `register` (201) ve `resend-code` (202) yanıtı.
class CodeSentResult {
  const CodeSentResult({required this.message, required this.email, this.resendAvailableIn = 60});
  final String message;
  final String email;

  /// Tekrar gönder için kalan saniye.
  final int resendAvailableIn;

  factory CodeSentResult.fromJson(Json j, {String? email}) => CodeSentResult(
    message: '${j['message'] ?? ''}',
    email: '${j['email'] ?? email ?? ''}',
    resendAvailableIn: asInt(j['resend_available_in'], 60),
  );
}

enum CodePurpose { verify, reset }

/// Kayıt formu.
class RegisterInput {
  const RegisterInput({
    required this.role,
    required this.name,
    required this.email,
    required this.password,
    required this.termsAccepted,
  });
  final String role; // AppRole.customer | AppRole.merchant
  final String name;
  final String email;
  final String password;
  final bool termsAccepted;
}
