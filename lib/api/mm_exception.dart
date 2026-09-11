class MmException implements Exception {
  const MmException(this.message, {this.statusCode, this.id});

  final String message;
  final int? statusCode;
  final String? id;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  bool get needsMfa =>
      id == 'mfa.validate.app_error' ||
      id == 'api.user.check_user_mfa.mfa.app_error' ||
      (message.toLowerCase().contains('mfa') && isUnauthorized);

  @override
  String toString() => message;
}
