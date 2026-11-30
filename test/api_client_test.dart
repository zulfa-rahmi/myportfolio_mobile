import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

http.Response jsonResponse(Object body, int status) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> experienceEnvelope({String pk = 'exp-1'}) => {
  'pk': pk,
  'fields': {
    'title': 'Staff Business Development',
    'organization': 'Open House Fasilkom UI',
    'description': 'Mengelola kerja sama sponsor.',
    'category': 'organization',
    'category_display': 'Organization',
    'thumbnail': null,
    'started_at': '2025-01-01',
    'ended_at': null,
    'is_current': true,
    'started_label': 'Jan 2025',
    'ended_label': null,
    'star_count': 2,
    'is_starred': false,
    'starred_by_names': ['alice', 'bob'],
  },
};

void main() {
  group('ApiClient experiences', () {
    test('getExperiences is public and unwraps pk/fields', () async {
      late http.Request captured;
      final client = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async {
          captured = request;
          return jsonResponse([experienceEnvelope()], 200);
        }),
      );

      final result = await client.getExperiences();

      expect(captured.method, 'GET');
      expect(captured.url.toString(), 'http://test/api/v1/experiences/');
      expect(captured.headers.containsKey('Authorization'), isFalse);

      expect(result, hasLength(1));
      expect(result.first.id, 'exp-1');
      expect(result.first.title, 'Staff Business Development');
      expect(result.first.isCurrent, isTrue);
      expect(result.first.endedAt, isNull);
      expect(result.first.starCount, 2);
      expect(result.first.starredByNames, ['alice', 'bob']);
    });

    test('tolerates null dates and labels from the API', () async {
      final item = experienceEnvelope();
      (item['fields'] as Map<String, dynamic>)
        ..['started_at'] = null
        ..['started_label'] = null
        ..['is_current'] = false;
      final client = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async => jsonResponse([item], 200)),
      );

      final result = await client.getExperiences();

      expect(result.single.startedAt, isNull);
      expect(result.single.startedLabel, '');
      expect(result.single.endedLabel, isNull);
      expect(result.single.periodLabel, '-');
    });

    test('createExperience sends token and snake_case body', () async {
      late http.Request captured;
      final client = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async {
          captured = request;
          return jsonResponse(experienceEnvelope(pk: 'new-id'), 201);
        }),
      );

      final created = await client.createExperience(
        const Experience(
          title: 'Staff Business Development',
          organization: 'Open House Fasilkom UI',
          description: 'Mengelola kerja sama sponsor.',
          category: 'internship',
          startedAt: '2025-01-01',
          isCurrent: true,
        ),
        token: 'secret',
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/v1/experiences/');
      expect(captured.headers['Authorization'], 'Token secret');
      expect(jsonDecode(captured.body), {
        'title': 'Staff Business Development',
        'organization': 'Open House Fasilkom UI',
        'description': 'Mengelola kerja sama sponsor.',
        'category': 'internship',
        'thumbnail': null,
        'started_at': '2025-01-01',
        'ended_at': null,
        'is_current': true,
      });
      expect(created.id, 'new-id');
    });

    test('deleteExperience sends DELETE with token', () async {
      late http.Request captured;
      final client = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async {
          captured = request;
          return http.Response('', 204);
        }),
      );

      await client.deleteExperience('exp-1', token: 'secret');

      expect(captured.method, 'DELETE');
      expect(captured.url.path, '/api/v1/experiences/exp-1/');
      expect(captured.headers['Authorization'], 'Token secret');
    });

    test('non-2xx responses throw ApiException with the status', () async {
      final client = ApiClient(
        baseUrl: 'http://test',
        client: MockClient(
          (request) async => jsonResponse({'detail': 'Invalid token.'}, 401),
        ),
      );

      await expectLater(
        client.createExperience(
          const Experience(
            title: 't',
            organization: 'o',
            description: 'd',
            startedAt: '2025-01-01',
          ),
          token: 'bad',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.displayMessage,
                'displayMessage',
                'Invalid token.',
              ),
        ),
      );
    });
  });

  group('ApiException.displayMessage', () {
    test('joins DRF field errors', () {
      const error = ApiException(
        400,
        '{"title":["Title cannot be empty."],"ended_at":"Bad date."}',
      );

      expect(error.displayMessage, contains('title: Title cannot be empty.'));
      expect(error.displayMessage, contains('ended_at: Bad date.'));
    });

    test('falls back to the status code for non-JSON bodies', () {
      const error = ApiException(500, '<html>oops</html>');

      expect(error.displayMessage, 'Request failed with status 500.');
    });
  });

  group('AuthState', () {
    test('clearSession drops the token without calling the server', () {
      var calls = 0;
      final apiClient = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async {
          calls++;
          return http.Response('', 204);
        }),
      );
      final auth = AuthState(apiClient, initialToken: 'secret');

      auth.clearSession();

      expect(auth.isLoggedIn, isFalse);
      expect(calls, 0);
    });

    test('logout clears the token even if the server answers 401', () async {
      final apiClient = ApiClient(
        baseUrl: 'http://test',
        client: MockClient(
          (request) async => jsonResponse({'detail': 'Invalid token.'}, 401),
        ),
      );
      final auth = AuthState(apiClient, initialToken: 'stale');

      await auth.logout();

      expect(auth.isLoggedIn, isFalse);
    });
  });
}
