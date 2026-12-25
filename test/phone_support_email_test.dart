import 'package:coolcare_mobile/features/account/phone_support_email.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('support email has readable subject and useful request details', () {
    final uri = buildPhoneSupportEmailUri(
      fullName: 'Nguyễn Minh An',
      accountEmail: 'customer01@example.com',
      phone: '0901234567',
    );

    expect(uri.scheme, 'mailto');
    expect(uri.path, 'coolcare274@gmail.com');
    expect(uri.queryParameters['subject'],
        'Yêu cầu hỗ trợ xác minh số điện thoại CoolCare');
    expect(uri.queryParameters['body'], contains('customer01@example.com'));
    expect(uri.queryParameters['body'], contains('0901234567'));
    expect(uri.queryParameters['body'], contains('hướng dẫn cách xác minh'));
    expect(uri.toString(), isNot(contains('Yêu+cầu')));
    expect(uri.toString(), contains('%20'));
  });
}
