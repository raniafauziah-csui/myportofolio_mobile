import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:provider/provider.dart';

const String _baseUrl = 'https://api.example.com';
const String _experienceId = '5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210';

Map<String, dynamic> _experienceJson({
  String title = 'Research Assistant',
  String category = 'research',
  String description = 'Supported a university research project',
}) => <String, dynamic>{
  'id': _experienceId,
  'title': title,
  'description': description,
  'category': category,
  'thumbnail': null,
  'started_at': '2024-01-15',
  'ended_at': null,
  'is_ongoing': true,
  'star_count': 4,
  'is_starred': true,
};

Widget _buildApp(ApiClient api, {String? initialToken}) {
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider<AuthState>(
        create: (_) => AuthState(api, initialToken: initialToken),
      ),
    ],
    child: const MaterialApp(home: ExperienceListScreen()),
  );
}

Finder _richTextContaining(String text) {
  return find.byWidgetPredicate(
    (Widget widget) =>
        widget is RichText && widget.text.toPlainText().contains(text),
  );
}

http.Response _jsonResponse(Object body, int statusCode) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: const <String, String>{'content-type': 'application/json'},
);

void main() {
  testWidgets('Empty experience list still supports pull to refresh', (
    WidgetTester tester,
  ) async {
    final client = MockClient((_) async => _jsonResponse(<dynamic>[], 200));

    await tester.pumpWidget(
      _buildApp(ApiClient(client: client, baseUrl: _baseUrl)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No experiences found.'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('Experience card opens a detail screen with every field', (
    WidgetTester tester,
  ) async {
    final client = MockClient(
      (_) async => _jsonResponse(<dynamic>[_experienceJson()], 200),
    );

    await tester.pumpWidget(
      _buildApp(ApiClient(client: client, baseUrl: _baseUrl)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Research Assistant'), findsOneWidget);

    await tester.tap(find.text('Research Assistant'));
    await tester.pumpAndSettle();

    expect(find.byType(ExperienceDetailScreen), findsOneWidget);
    expect(_richTextContaining('Id: $_experienceId'), findsOneWidget);
    expect(_richTextContaining('Title: Research Assistant'), findsOneWidget);
    expect(_richTextContaining('Category: research'), findsOneWidget);
    expect(
      _richTextContaining(
        'Description: Supported a university research project',
      ),
      findsOneWidget,
    );
    expect(_richTextContaining('Thumbnail: -'), findsOneWidget);
    expect(_richTextContaining('Started at: 2024-01-15'), findsOneWidget);
    expect(_richTextContaining('Ended at: -'), findsOneWidget);
    expect(_richTextContaining('Ongoing: Yes'), findsOneWidget);
    expect(_richTextContaining('Star count: 4'), findsOneWidget);
    expect(_richTextContaining('Starred: Yes'), findsOneWidget);
  });

  testWidgets('Adding experience requires login and sends the auth token', (
    WidgetTester tester,
  ) async {
    bool created = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'GET') {
        return _jsonResponse(
          created ? <dynamic>[_experienceJson()] : <dynamic>[],
          200,
        );
      }
      if (request.url.path == '/api/v1/auth/token/') {
        return _jsonResponse(<String, String>{'token': 'abc123'}, 200);
      }
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token abc123');
        expect(jsonDecode(request.body), <String, dynamic>{
          'title': 'Research Assistant',
          'description': 'Build research tooling',
          'category': 'full-time',
          'thumbnail': null,
          'started_at': formatDateOnly(DateTime.now()),
          'ended_at': null,
        });
        created = true;
        return _jsonResponse(_experienceJson(), 201);
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });
    final api = ApiClient(client: client, baseUrl: _baseUrl);

    await tester.pumpWidget(_buildApp(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add experience'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(0), 'rania');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Add Experience'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Research Assistant',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Build research tooling',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Experience berhasil ditambahkan.'), findsOneWidget);
    expect(find.text('Research Assistant'), findsOneWidget);
  });

  testWidgets('Editing experience sends changes and refreshes the list', (
    WidgetTester tester,
  ) async {
    bool updated = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'GET') {
        return _jsonResponse(<dynamic>[
          _experienceJson(
            description: updated
                ? 'Updated research description'
                : 'Supported a university research project',
          ),
        ], 200);
      }
      if (request.url.path.endsWith('/$_experienceId/') &&
          request.method == 'PATCH') {
        expect(request.headers['Authorization'], 'Token abc123');
        expect(jsonDecode(request.body), <String, dynamic>{
          'title': 'Research Assistant',
          'description': 'Updated research description',
          'category': 'research',
          'thumbnail': null,
          'started_at': '2024-01-15',
          'ended_at': null,
        });
        updated = true;
        return _jsonResponse(
          _experienceJson(description: 'Updated research description'),
          200,
        );
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });

    await tester.pumpWidget(
      _buildApp(
        ApiClient(client: client, baseUrl: _baseUrl),
        initialToken: 'abc123',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Experience actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Experience'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Updated research description',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Experience berhasil diperbarui.'), findsOneWidget);
    expect(
      find.text('research\nUpdated research description\n2024-01-15 — -'),
      findsOneWidget,
    );
  });

  testWidgets('Deleting experience requires confirmation and refreshes', (
    WidgetTester tester,
  ) async {
    bool deleted = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'GET') {
        return _jsonResponse(
          deleted ? <dynamic>[] : <dynamic>[_experienceJson()],
          200,
        );
      }
      if (request.url.path.endsWith('/$_experienceId/') &&
          request.method == 'DELETE') {
        expect(request.headers['Authorization'], 'Token abc123');
        deleted = true;
        return http.Response('', 204);
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });

    await tester.pumpWidget(
      _buildApp(
        ApiClient(client: client, baseUrl: _baseUrl),
        initialToken: 'abc123',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Experience actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Experience?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Experience berhasil dihapus.'), findsOneWidget);
    expect(find.text('No experiences found.'), findsOneWidget);
  });

  testWidgets('401 response clears the session and asks for login again', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'GET') {
        return _jsonResponse(<dynamic>[], 200);
      }
      if (request.url.path == '/api/v1/experiences/' &&
          request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token stale');
        return http.Response('unauthorized', 401);
      }
      if (request.url.path == '/api/v1/auth/token/') {
        return _jsonResponse(<String, String>{'token': 'fresh'}, 200);
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });
    final api = ApiClient(client: client, baseUrl: _baseUrl);

    await tester.pumpWidget(_buildApp(api, initialToken: 'stale'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add experience'));
    await tester.pumpAndSettle();
    expect(find.text('Add Experience'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Research Assistant',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Build research tooling',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Sesi login berakhir. Silakan login lagi.'),
      findsOneWidget,
    );
    expect(find.text('Username'), findsWidgets);
    expect(
      tester.element(find.byType(MaterialApp)).read<AuthState>().token,
      isNull,
    );
  });
}
