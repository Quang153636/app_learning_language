import 'package:app_learning_language/features/auth/presentation/local_registration_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'D10 local policy carries approved versions and full HIBP disclosure',
    () {
      expect(localTermsVersion, 'local-test-terms-2026-12-21-v2');
      expect(localPrivacyVersion, 'local-test-privacy-2026-12-21-v2');
      expect(
        localTermsText,
        contains('Người vận hành tự đọc toàn bộ Điều khoản'),
      );
      expect(localTermsText, contains('năm ký tự đầu của mã băm SHA-1'));
      expect(
        localPrivacyText,
        contains('web server log có thể được giữ tối đa 31 ngày'),
      );
      expect(
        localPrivacyText,
        contains('Không công bố số điện thoại/email cá nhân'),
      );
      expect(localPrivacyText, contains('không cấp quyền Community'));
    },
  );
}
