// LiveDriverRepository.uploadMyDocument sends what
// backend/app/api/v1/drivers.py (POST /drivers/me/documents) expects, and
// the mock follows the same file rules.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

import 'support/fake_adapter.dart';

void main() {
  test('live: a multipart form with the type, the date and the file', () async {
    final adapter = FakeAdapter(
      (_) async => FakeReply(201, {
        'id': '7c1d2e3f-0a1b-4c2d-8e3f-1a2b3c4d5e09',
        'document_type': 'ghana_card',
        'side': 'front',
        'status': 'pending',
        'original_filename': 'ghanaCard-front.jpg',
        'mime_type': 'image/jpeg',
        'file_size_bytes': 3,
        'expiry_date': '2031-05-01',
        'rejection_reason': null,
        'created_at': '2026-12-20T10:00:00Z',
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final result = await LiveDriverRepository(dio).uploadMyDocument(
      documentType: DocumentType.ghanaCard,
      bytes: const [1, 2, 3],
      filename: 'ghanaCard-front.jpg',
      contentType: 'image/jpeg',
      expiryDate: DateTime(2031, 5),
      side: DocumentSide.front,
    );
    expect(result.valueOrNull?.status, DocumentStatus.pending);
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/drivers/me/documents');
    final form = request.data as FormData;
    expect(Map.fromEntries(form.fields), {
      'document_type': 'ghana_card',
      'expiry_date': '2031-05-01',
      'side': 'front',
    });
    expect(result.valueOrNull?.side, DocumentSide.front);
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'ghanaCard-front.jpg');
  });

  test('live: the insurance standing', () async {
    final adapter = FakeAdapter(
      (_) async => const FakeReply(200, {
        'status': 'expired',
        'expiry_date': '2026-12-03',
        'renew_by': '2027-01-02',
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final standing = (await LiveDriverRepository(
      dio,
    ).myInsurance()).valueOrNull!;
    expect(adapter.requests.single.path, '/drivers/me/insurance');
    expect(standing.status, InsuranceStatus.expired);
    expect(standing.renewBy, DateTime(2027, 1, 2));
    expect(
      InsuranceStandingResponse.fromJson(const {
        'status': 'something_new',
        'expiry_date': null,
        'renew_by': null,
      }).status,
      InsuranceStatus.unknown,
    );
  });

  group('mock', () {
    late MockBackend backend;
    late String token;

    setUp(() {
      backend = MockBackend(platformFeePerSeat: '0.50');
      token = backend
          .login(
            const LoginRequest(
              identifier: MockBackend.driverPhone,
              password: MockBackend.seedPassword,
            ),
          )
          .valueOrNull!
          .accessToken;
    });

    test('an upload waits for review and joins the list', () {
      final before = backend.driverDocuments(token).valueOrNull!.length;
      final uploaded = backend.uploadDriverDocument(
        token,
        documentType: DocumentType.profilePhoto,
        size: 1000,
        filename: 'photo-photo.jpg',
        contentType: 'image/jpeg',
      );
      expect(uploaded.valueOrNull?.status, DocumentStatus.pending);
      expect(backend.driverDocuments(token).valueOrNull, hasLength(before + 1));
    });

    test('the server\'s file rules: type, size and a past expiry', () {
      String? code({
        int size = 10,
        String type = 'image/png',
        DateTime? expiry,
      }) => backend
          .uploadDriverDocument(
            token,
            documentType: DocumentType.driverLicense,
            size: size,
            filename: 'f',
            contentType: type,
            expiryDate: expiry,
          )
          .failureOrNull
          ?.code;
      expect(code(type: 'application/x-msdownload'), 'FILE_VALIDATION_ERROR');
      expect(code(size: 6 * 1024 * 1024), 'PAYLOAD_TOO_LARGE');
      expect(code(expiry: DateTime.utc(2020)), 'VALIDATION_ERROR');
      expect(code(), isNull);
    });
  });
}
