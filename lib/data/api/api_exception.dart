enum ApiFailureKind { unreachable, serverError, malformedResponse, notFound }

class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.endpoint});

  final ApiFailureKind kind;
  final String message;
  final String? endpoint;

  @override
  String toString() => 'ApiException($kind): $message${endpoint ?? ''}';
}
