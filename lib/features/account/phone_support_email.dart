const phoneSupportEmail = 'coolcare274@gmail.com';

Uri buildPhoneSupportEmailUri({
  required String fullName,
  required String accountEmail,
  required String phone,
}) {
  const subject = 'Yêu cầu hỗ trợ xác minh số điện thoại CoolCare';
  final body = '''Kính gửi bộ phận hỗ trợ CoolCare,

Tôi muốn cập nhật số điện thoại cho tài khoản CoolCare nhưng hệ thống thông báo số này đã liên kết với tài khoản khác.

Họ tên: ${fullName.trim()}
Email tài khoản CoolCare: ${accountEmail.trim()}
Số điện thoại cần xác minh: ${phone.trim()}

Tôi đang sử dụng số điện thoại trên. Nhờ bộ phận hỗ trợ hướng dẫn cách xác minh quyền sử dụng và xử lý liên kết cũ nếu đủ điều kiện.

Trân trọng,
${fullName.trim()}''';
  final query = <String, String>{'subject': subject, 'body': body}.entries
      .map((entry) => '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value)}')
      .join('&');
  return Uri(scheme: 'mailto', path: phoneSupportEmail, query: query);
}
