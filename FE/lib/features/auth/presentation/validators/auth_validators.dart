bool isValidEmailAddress(String email) {
  final at = email.indexOf('@');
  return at > 0 &&
      at == email.lastIndexOf('@') &&
      email.indexOf('.', at) > at + 1 &&
      email.indexOf('.', at) < email.length - 1 &&
      !email.contains(RegExp(r'\s'));
}
