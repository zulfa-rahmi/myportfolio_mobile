import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Widget buildApp(http.Client client) {
  final apiClient = ApiClient(baseUrl: 'http://test', client: client);

  return MultiProvider(
    providers: [
      Provider.value(value: apiClient),
      ChangeNotifierProvider(create: (context) => AuthState(apiClient)),
    ],
    child: const MaterialApp(home: ExperienceListScreen()),
  );
}

http.Response jsonResponse(Object body, int status) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(
      buildApp(MockClient((request) async => jsonResponse([], 200))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pengalaman.'), findsOneWidget);
  });

  testWidgets('shows the entries returned by the API', (tester) async {
    final body = [
      {
        'pk': 'exp-1',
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
        },
      },
    ];

    await tester.pumpWidget(
      buildApp(MockClient((request) async => jsonResponse(body, 200))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Staff Business Development'), findsOneWidget);
  });

  testWidgets('shows an error with a working Retry button', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      buildApp(
        MockClient((request) async {
          calls++;
          return calls == 1
              ? http.Response('boom', 500)
              : jsonResponse([], 200);
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pengalaman.'), findsOneWidget);
    expect(calls, 2);
  });
}
