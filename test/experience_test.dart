import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/experience.dart';

void main() {
  test('Experience maps API fields and nullable date values', () {
    final Experience experience = Experience.fromJson({
      'id': '5b4722b3-2b4e-4e8c-9aef-b0ff4d3e3210',
      'title': 'Research Assistant',
      'description': 'Supported a university research project',
      'category': 'research',
      'thumbnail': null,
      'started_at': '2024-01-15',
      'ended_at': null,
      'is_ongoing': true,
      'star_count': 4,
      'is_starred': true,
    });

    expect(experience.title, 'Research Assistant');
    expect(experience.category, 'research');
    expect(experience.thumbnail, isNull);
    expect(experience.startedAt, DateTime(2024, 1, 15));
    expect(experience.endedAt, isNull);
    expect(experience.isOngoing, isTrue);
    expect(experience.starCount, 4);
    expect(experience.isStarred, isTrue);
  });

  test('Experience serializes editable fields using API date format', () {
    final Experience experience = Experience(
      id: 'server-id',
      title: 'Research Assistant',
      description: 'Supported a university research project',
      category: 'research',
      startedAt: DateTime(2024, 1, 15),
      endedAt: DateTime(2024, 6, 30),
      isOngoing: false,
      starCount: 4,
      isStarred: true,
    );

    expect(experience.toJson(), {
      'title': 'Research Assistant',
      'description': 'Supported a university research project',
      'category': 'research',
      'thumbnail': null,
      'started_at': '2024-01-15',
      'ended_at': '2024-06-30',
    });
  });
}
