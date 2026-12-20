import 'package:trosky_core/trosky_core.dart';

import '../dto/identity_dto.dart';
import '../repositories/identity_repository.dart';

/// Mock mode: starts unverified; a sent card waits for review. Answers
/// like the backend: 409 while one waits or once verified, 422 for a bad
/// number.
class MockGhanaCardRepository implements GhanaCardRepository {
  MockGhanaCardRepository({this.latency = Duration.zero});

  final Duration latency;
  GhanaCardStatusResponse _current = const GhanaCardStatusResponse.unverified();

  @override
  Future<Result<GhanaCardStatusResponse>> status() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return Ok(_current);
  }

  @override
  Future<Result<GhanaCardStatusResponse>> submit({
    required String cardNumber,
    required UploadPhoto cardFront,
    required UploadPhoto selfie,
    required String idempotencyKey,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (_current.status == GhanaCardStatus.pending ||
        _current.status == GhanaCardStatus.verified) {
      return const Err(
        ConflictFailure(
          code: 'GHANA_CARD_ALREADY_SUBMITTED',
          message: 'Your Ghana Card is already with us.',
          statusCode: 409,
        ),
      );
    }
    if (!RegExp(r'^GHA-\d{9}-\d$').hasMatch(cardNumber)) {
      return const Err(
        ValidationFailure(
          code: 'VALIDATION_ERROR',
          message: 'Enter the number as printed: GHA-123456789-0.',
          statusCode: 422,
        ),
      );
    }
    final masked = cardNumber.length == 15
        ? '${cardNumber.substring(0, 4)}•••••${cardNumber.substring(9)}'
        : null;
    _current = GhanaCardStatusResponse(
      status: GhanaCardStatus.pending,
      cardNumber: masked,
      submittedAt: DateTime.now().toUtc(),
    );
    return Ok(_current);
  }
}

/// Mock mode: one contact to start, kept in memory.
class MockTrustedContactsRepository implements TrustedContactsRepository {
  MockTrustedContactsRepository({this.latency = Duration.zero});

  final Duration latency;
  final List<EmergencyContactResponse> _contacts = [
    EmergencyContactResponse(
      id: 'mock-contact-1',
      name: 'Ama Asante',
      phoneNumber: '+233244123456',
      relationshipLabel: 'Sister',
      isPrimary: true,
      createdAt: DateTime.utc(2026, 11, 2),
    ),
  ];
  var _next = 2;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Result<List<EmergencyContactResponse>>> list() async {
    await _wait();
    return Ok(List.unmodifiable(_contacts));
  }

  @override
  Future<Result<EmergencyContactResponse>> add(
    EmergencyContactCreateRequest request, {
    required String idempotencyKey,
  }) async {
    await _wait();
    final contact = EmergencyContactResponse(
      id: 'mock-contact-${_next++}',
      name: request.name,
      phoneNumber: request.phoneNumber,
      relationshipLabel: request.relationshipLabel,
      isPrimary: request.isPrimary || _contacts.isEmpty,
      createdAt: DateTime.now().toUtc(),
    );
    _contacts.add(contact);
    return Ok(contact);
  }

  @override
  Future<Result<void>> delete(String contactId) async {
    await _wait();
    _contacts.removeWhere((contact) => contact.id == contactId);
    return const Ok(null);
  }
}
