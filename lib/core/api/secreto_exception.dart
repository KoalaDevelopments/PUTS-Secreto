/// Error codes from api/CONTRACT.md (v1), plus client-side codes.
enum SecretoErrorCode {
  validationError('validation_error'),
  unauthorized('unauthorized'),
  notFound('not_found'),
  nameTaken('name_taken'),
  eventClosed('event_closed'),
  alreadyDrawn('already_drawn'),
  notDrawn('not_drawn'),
  drawImpossible('draw_impossible'),
  internalError('internal_error'),

  /// No connection, DNS failure, timeout.
  network('network'),

  /// The app has no token for this event (never joined or left it).
  notJoined('not_joined'),

  /// Unexpected status or body.
  unknown('unknown');

  const SecretoErrorCode(this.wire);

  final String wire;

  static SecretoErrorCode fromWire(String? value) => values.firstWhere(
    (c) => c.wire == value,
    orElse: () => SecretoErrorCode.unknown,
  );
}

class SecretoException implements Exception {
  const SecretoException(
    this.code,
    this.message, {
    this.statusCode,
    this.details,
    this.cause,
  });

  final SecretoErrorCode code;

  /// Human readable, PT-BR. Comes from the server when available.
  final String message;
  final int? statusCode;
  final Object? details;
  final Object? cause;

  @override
  String toString() =>
      'SecretoException(${code.wire}, status: $statusCode, $message)';
}
