import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/screens/skill_detail_screen.dart';
import 'package:myportofolio_mobile/screens/skill_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

const String _baseUrl = 'https://api.example.com';

Map<String, dynamic> _skillJson({
  String name = 'Flutter',
  String category = 'programming',
  String description = 'Mobile app development',
}) => <String, dynamic>{
  'id': '5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210',
  'name': name,
  'category': category,
  'description': description,
  'icon_url': null,
  'star_count': 3,
  'is_starred': false,
};

Widget _buildApp(ApiClient api, {String? initialToken}) {
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider<AuthState>(
        create: (_) => AuthState(api, initialToken: initialToken),
      ),
    ],
    child: const MaterialApp(home: SkillListScreen()),
  );
}

Finder _richTextContaining(String text) {
  return find.byWidgetPredicate(
    (Widget widget) =>
        widget is RichText && widget.text.toPlainText().contains(text),
  );
}

void main() {
  testWidgets('Empty skill list still supports pull to refresh', (
    WidgetTester tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode(<dynamic>[]),
        200,
        headers: const <String, String>{'content-type': 'application/json'},
      ),
    );

    await tester.pumpWidget(
      _buildApp(ApiClient(client: client, baseUrl: _baseUrl)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No skills found.'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('Skill card opens the detail screen', (
    WidgetTester tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode(<dynamic>[_skillJson()]),
        200,
        headers: const <String, String>{'content-type': 'application/json'},
      ),
    );

    await tester.pumpWidget(
      _buildApp(ApiClient(client: client, baseUrl: _baseUrl)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('programming\nMobile app development'), findsOneWidget);

    await tester.tap(find.text('Flutter'));
    await tester.pumpAndSettle();

    expect(find.byType(SkillDetailScreen), findsOneWidget);
    expect(
      _richTextContaining('Id: 5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210'),
      findsOneWidget,
    );
    expect(_richTextContaining('Category: programming'), findsOneWidget);
    expect(
      _richTextContaining('Description: Mobile app development'),
      findsOneWidget,
    );
    expect(_richTextContaining('Icon URL: -'), findsOneWidget);
    expect(_richTextContaining('Star count: 3'), findsOneWidget);
    expect(_richTextContaining('Starred: No'), findsOneWidget);
  });

  testWidgets('Adding a skill requires login and sends the auth token', (
    WidgetTester tester,
  ) async {
    bool created = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/skills/' && request.method == 'GET') {
        return http.Response(
          jsonEncode(created ? <dynamic>[_skillJson()] : <dynamic>[]),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/v1/auth/token/') {
        return http.Response(
          jsonEncode(<String, String>{'token': 'abc123'}),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/v1/skills/' && request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token abc123');
        expect(jsonDecode(request.body), <String, dynamic>{
          'name': 'Flutter',
          'category': 'programming',
          'description': 'Build mobile apps',
          'icon_url': null,
        });
        created = true;
        return http.Response(
          jsonEncode(_skillJson()),
          201,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });
    final api = ApiClient(client: client, baseUrl: _baseUrl);

    await tester.pumpWidget(_buildApp(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add skill'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsWidgets);

    final usernameField = find.byType(TextFormField).at(0);
    final passwordField = find.byType(TextFormField).at(1);
    await tester.enterText(usernameField, 'rania');
    await tester.enterText(passwordField, 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Add Skill'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Flutter');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Build mobile apps',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Skill berhasil ditambahkan.'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
  });

  testWidgets('Editing a skill sends changes and refreshes the list', (
    WidgetTester tester,
  ) async {
    bool updated = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/skills/' && request.method == 'GET') {
        return http.Response(
          jsonEncode(<dynamic>[
            _skillJson(
              description: updated
                  ? 'Updated mobile app development'
                  : 'Mobile app development',
            ),
          ]),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.path.endsWith('/5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210/') &&
          request.method == 'PATCH') {
        expect(request.headers['Authorization'], 'Token abc123');
        expect(jsonDecode(request.body), <String, dynamic>{
          'name': 'Flutter',
          'category': 'programming',
          'description': 'Updated mobile app development',
          'icon_url': null,
        });
        updated = true;
        return http.Response(
          jsonEncode(_skillJson(description: 'Updated mobile app development')),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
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

    await tester.tap(find.byTooltip('Skill actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Skill'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Updated mobile app development',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Skill berhasil diperbarui.'), findsOneWidget);
    expect(
      find.text('programming\nUpdated mobile app development'),
      findsOneWidget,
    );
  });

  testWidgets('Deleting a skill requires confirmation and refreshes the list', (
    WidgetTester tester,
  ) async {
    bool deleted = false;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/skills/' && request.method == 'GET') {
        return http.Response(
          jsonEncode(deleted ? <dynamic>[] : <dynamic>[_skillJson()]),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.path.endsWith('/5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210/') &&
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

    await tester.tap(find.byTooltip('Skill actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Skill?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Skill berhasil dihapus.'), findsOneWidget);
    expect(find.text('No skills found.'), findsOneWidget);
  });

  testWidgets('401 response clears the session and asks for login again', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/skills/' && request.method == 'GET') {
        return http.Response(
          jsonEncode(<dynamic>[]),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/v1/skills/' && request.method == 'POST') {
        expect(request.headers['Authorization'], 'Token stale');
        return http.Response('unauthorized', 401);
      }
      if (request.url.path == '/api/v1/auth/token/') {
        return http.Response(
          jsonEncode(<String, String>{'token': 'fresh'}),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      throw StateError('Unexpected request: ${request.method} ${request.url}');
    });
    final api = ApiClient(client: client, baseUrl: _baseUrl);

    await tester.pumpWidget(_buildApp(api, initialToken: 'stale'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add skill'));
    await tester.pumpAndSettle();
    expect(find.text('Add Skill'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Flutter');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Build mobile apps',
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
