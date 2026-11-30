import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({super.key, required this.experience});

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(experience.title)),
      drawer: const LeftDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (experience.thumbnail != null &&
                experience.thumbnail!.isNotEmpty)
              Image.network(
                experience.thumbnail!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  height: 160,
                  child: Center(child: Icon(Icons.broken_image, size: 48)),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              experience.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            _InfoRow(label: 'Id', value: experience.id),
            _InfoRow(label: 'Title', value: experience.title),
            _InfoRow(label: 'Category', value: experience.category),
            _InfoRow(label: 'Description', value: experience.description),
            _InfoRow(label: 'Thumbnail', value: experience.thumbnail ?? '-'),
            _InfoRow(
              label: 'Started at',
              value: formatDateOnly(experience.startedAt),
            ),
            _InfoRow(
              label: 'Ended at',
              value: formatDateOnly(experience.endedAt),
            ),
            _InfoRow(
              label: 'Ongoing',
              value: experience.isOngoing ? 'Yes' : 'No',
            ),
            _InfoRow(label: 'Star count', value: '${experience.starCount}'),
            _InfoRow(
              label: 'Starred',
              value: experience.isStarred ? 'Yes' : 'No',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyLarge,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
