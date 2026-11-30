import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceListScreen extends StatefulWidget {
  const ExperienceListScreen({super.key});

  @override
  State<ExperienceListScreen> createState() => _ExperienceListScreenState();
}

class _ExperienceListScreenState extends State<ExperienceListScreen> {
  late Future<List<Experience>> _experiencesFuture;

  @override
  void initState() {
    super.initState();
    _experiencesFuture = context.read<ApiClient>().getExperiences();
  }

  Future<void> _reload() async {
    final future = context.read<ApiClient>().getExperiences();
    setState(() {
      _experiencesFuture = future;
    });
    await future;
  }

  Future<void> _handleSessionExpired() async {
    if (!mounted) return;
    context.read<AuthState>().clearSession();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sesi login berakhir. Silakan login lagi.')),
    );
    await ensureLoggedIn(context);
  }

  Future<void> _handleApiException(ApiException error, String action) async {
    if (error.statusCode == 401) {
      await _handleSessionExpired();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal $action (${error.statusCode}): ${error.message}'),
      ),
    );
  }

  Future<void> _addExperience() async {
    if (!await ensureLoggedIn(context) || !mounted) return;

    final Experience? experience = await showDialog<Experience>(
      context: context,
      builder: (_) => const ExperienceFormDialog(),
    );
    if (experience == null || !mounted) return;

    final String? token = context.read<AuthState>().token;
    if (token == null) {
      await _handleSessionExpired();
      return;
    }

    try {
      await context.read<ApiClient>().createExperience(
        experience,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _experiencesFuture = context.read<ApiClient>().getExperiences();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Experience berhasil ditambahkan.')),
      );
    } on ApiException catch (error) {
      await _handleApiException(error, 'menambahkan experience');
    } on http.ClientException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat terhubung ke server: $error')),
      );
    }
  }

  Future<void> _editExperience(Experience currentExperience) async {
    if (!await ensureLoggedIn(context) || !mounted) return;

    final Experience? experience = await showDialog<Experience>(
      context: context,
      builder: (_) => ExperienceFormDialog(experience: currentExperience),
    );
    if (experience == null || !mounted) return;

    final String? token = context.read<AuthState>().token;
    if (token == null) {
      await _handleSessionExpired();
      return;
    }

    try {
      await context.read<ApiClient>().updateExperience(
        experience,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _experiencesFuture = context.read<ApiClient>().getExperiences();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Experience berhasil diperbarui.')),
      );
    } on ApiException catch (error) {
      await _handleApiException(error, 'memperbarui experience');
    } on http.ClientException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat terhubung ke server: $error')),
      );
    }
  }

  Future<void> _deleteExperience(Experience experience) async {
    if (!await ensureLoggedIn(context) || !mounted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Experience?'),
        content: Text('Are you sure you want to delete ${experience.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final String? token = context.read<AuthState>().token;
    if (token == null) {
      await _handleSessionExpired();
      return;
    }

    try {
      await context.read<ApiClient>().deleteExperience(
        experience.id,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _experiencesFuture = context.read<ApiClient>().getExperiences();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Experience berhasil dihapus.')),
      );
    } on ApiException catch (error) {
      await _handleApiException(error, 'menghapus experience');
    } on http.ClientException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat terhubung ke server: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Achievements: Experience')),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExperience,
        icon: const Icon(Icons.add),
        label: const Text('Add experience'),
      ),
      body: FutureBuilder<List<Experience>>(
        future: _experiencesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Failed to load experiences: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final experiences = snapshot.data ?? const <Experience>[];

          if (experiences.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.sizeOf(context).height - 120,
                  ),
                  child: const Center(child: Text('No experiences found.')),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              itemCount: experiences.length,
              itemBuilder: (context, index) {
                final experience = experiences[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.work_outline),
                    title: Text(experience.title),
                    subtitle: Text(
                      '${experience.category}\n'
                      '${experience.description}\n'
                      '${formatDateOnly(experience.startedAt)} — '
                      '${formatDateOnly(experience.endedAt)}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<_ExperienceAction>(
                      tooltip: 'Experience actions',
                      onSelected: (action) async {
                        switch (action) {
                          case _ExperienceAction.edit:
                            await _editExperience(experience);
                            break;
                          case _ExperienceAction.delete:
                            await _deleteExperience(experience);
                            break;
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: _ExperienceAction.edit,
                          child: Text('Edit'),
                        ),
                        PopupMenuItem(
                          value: _ExperienceAction.delete,
                          child: Text('Delete'),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              ExperienceDetailScreen(experience: experience),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

enum _ExperienceAction { edit, delete }

class ExperienceFormDialog extends StatefulWidget {
  const ExperienceFormDialog({super.key, this.experience});

  final Experience? experience;

  @override
  State<ExperienceFormDialog> createState() => _ExperienceFormDialogState();
}

class _ExperienceFormDialogState extends State<ExperienceFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _thumbnailController = TextEditingController();
  String _category = 'full-time';
  late DateTime _startedAt;
  DateTime? _endedAt;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final experience = widget.experience;
    if (experience == null) {
      _startedAt = DateTime.now();
      return;
    }

    _titleController.text = experience.title;
    _descriptionController.text = experience.description;
    _thumbnailController.text = experience.thumbnail ?? '';
    _category = experience.category;
    _startedAt = experience.startedAt;
    _endedAt = experience.endedAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _thumbnailController.dispose();
    super.dispose();
  }

  String? _validateThumbnail(String? value) {
    final String url = value?.trim() ?? '';
    if (url.isEmpty) return null;

    final Uri? uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Thumbnail URL harus berupa alamat http/https yang valid.';
    }
    return null;
  }

  Future<void> _pickStartDate() async {
    final DateTime now = DateTime.now();
    final DateTime lastDate = DateTime(now.year + 10);
    final DateTime initialDate = _startedAt.isAfter(lastDate)
        ? lastDate
        : _startedAt;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: lastDate,
    );
    if (picked == null || !context.mounted) return;

    setState(() {
      _startedAt = DateTime(picked.year, picked.month, picked.day);
      _dateError = null;
    });
  }

  Future<void> _pickEndDate() async {
    final DateTime now = DateTime.now();
    final DateTime lastDate = DateTime(now.year + 10);
    final DateTime initialDate = _endedAt ?? _startedAt;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(lastDate) ? lastDate : initialDate,
      firstDate: _startedAt,
      lastDate: lastDate,
    );
    if (picked == null || !context.mounted) return;

    setState(() {
      _endedAt = DateTime(picked.year, picked.month, picked.day);
      _dateError = null;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final DateTime start = DateTime(
      _startedAt.year,
      _startedAt.month,
      _startedAt.day,
    );
    final DateTime? end = _endedAt == null
        ? null
        : DateTime(_endedAt!.year, _endedAt!.month, _endedAt!.day);

    if (end != null && end.isBefore(start)) {
      setState(() {
        _dateError = 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
      });
      return;
    }

    Navigator.of(context).pop(
      Experience(
        id: widget.experience?.id ?? '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _category,
        thumbnail: _thumbnailController.text.trim().isEmpty
            ? null
            : _thumbnailController.text.trim(),
        startedAt: start,
        endedAt: end,
        isOngoing: widget.experience?.isOngoing ?? end == null,
        starCount: widget.experience?.starCount ?? 0,
        isStarred: widget.experience?.isStarred ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.experience == null ? 'Add Experience' : 'Edit Experience',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Title cannot be empty.'
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(
                    value: 'internship',
                    child: Text('Internship'),
                  ),
                  DropdownMenuItem(value: 'research', child: Text('Research')),
                  DropdownMenuItem(
                    value: 'volunteer',
                    child: Text('Volunteer'),
                  ),
                  DropdownMenuItem(
                    value: 'part-time',
                    child: Text('Part-Time'),
                  ),
                  DropdownMenuItem(
                    value: 'full-time',
                    child: Text('Full-Time'),
                  ),
                  DropdownMenuItem(
                    value: 'freelance',
                    child: Text('Freelance'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Description cannot be empty.'
                    : null,
              ),
              TextFormField(
                controller: _thumbnailController,
                decoration: const InputDecoration(
                  labelText: 'Thumbnail URL (optional)',
                ),
                keyboardType: TextInputType.url,
                validator: _validateThumbnail,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.date_range),
                title: const Text('Start date'),
                subtitle: Text(formatDateOnly(_startedAt)),
                onTap: _pickStartDate,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available),
                title: const Text('End date (optional)'),
                subtitle: Text(formatDateOnly(_endedAt)),
                onTap: _pickEndDate,
              ),
              if (_dateError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _dateError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
