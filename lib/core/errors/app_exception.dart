class AppException implements Exception {
  const AppException(this.detail);
  final String detail;

  @override
  String toString() => detail;
}
