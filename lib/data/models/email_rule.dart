/// Sign-up is limited to University of Rwanda addresses (decision Q1):
/// `name@ur.ac.rw` or any subdomain such as `name@stud.ur.ac.rw`.
/// One demo account can be allowed through `config/access.allowedEmails`.
bool isUrEmail(String email) {
  final value = email.trim().toLowerCase();
  return RegExp(r'^[^\s@]+@([a-z0-9-]+\.)*ur\.ac\.rw$').hasMatch(value);
}

bool isAllowedEmail(String email, {List<String> allowList = const []}) {
  final value = email.trim().toLowerCase();
  return isUrEmail(value) ||
      allowList.map((e) => e.trim().toLowerCase()).contains(value);
}
