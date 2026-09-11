import 'package:flutter_test/flutter_test.dart';
import 'package:parley/api/mm_exception.dart';

void main() {
  test('needsMfa matches Mattermost MFA error ids', () {
    expect(
      const MmException('MFA required', id: 'mfa.validate.app_error').needsMfa,
      isTrue,
    );
    expect(
      const MmException(
        'check mfa',
        id: 'api.user.check_user_mfa.mfa.app_error',
      ).needsMfa,
      isTrue,
    );
  });

  test('isUnauthorized is only 401 and 403', () {
    expect(
      const MmException('expired', statusCode: 401).isUnauthorized,
      isTrue,
    );
    expect(
      const MmException('forbidden', statusCode: 403).isUnauthorized,
      isTrue,
    );
    expect(
      const MmException('offline', statusCode: null).isUnauthorized,
      isFalse,
    );
    expect(
      const MmException('server error', statusCode: 500).isUnauthorized,
      isFalse,
    );
  });

  test('needsMfa matches MFA wording on 401/403', () {
    expect(
      const MmException('MFA token required', statusCode: 401).needsMfa,
      isTrue,
    );
    expect(
      const MmException('invalid password', statusCode: 401).needsMfa,
      isFalse,
    );
  });
}
