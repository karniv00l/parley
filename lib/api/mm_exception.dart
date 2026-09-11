class MmException implements Exception {
  const MmException(this.message, {this.statusCode, this.id});

  final String message;
  final int? statusCode;
  final String? id;

  bool get needsMfa =>
      id == 'mfa.validate.app_error' ||
      id == 'api.user.check_user_mfa.mfa.app_error' ||
      (message.toLowerCase().contains('mfa') && statusCode == 401) ||
      (message.toLowerCase().contains('mfa') && statusCode == 403);

  @override
  String toString() => message;
}
