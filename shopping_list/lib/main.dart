import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Configure Supabase via --dart-define or by hardcoding defaults below.
// Example run (web):
// flutter run -d chrome \
//   --dart-define SUPABASE_URL=YOUR_URL \
//   --dart-define SUPABASE_ANON_KEY=YOUR_ANON_KEY
const String kSupabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
const String kSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // If keys are missing, show a setup screen so the app is still runnable.
  if (kSupabaseUrl.isEmpty || kSupabaseAnonKey.isEmpty) {
    runApp(const MissingConfigApp());
    return;
  }

  await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseAnonKey);
  runApp(const ShoppingListApp());
}

class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shopping List - Setup',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal)),
      home: Scaffold(
        appBar: AppBar(title: const Text('Shopping List - Setup')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: const [
              Text(
                'Не настроен Supabase',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('Добавьте ключи запуска:'),
              SizedBox(height: 8),
              SelectableText(
                'flutter run --dart-define SUPABASE_URL=ВАШ_URL '
                '--dart-define SUPABASE_ANON_KEY=ВАШ_ANON_KEY',
              ),
              SizedBox(height: 12),
              Text('Или отредактируйте kSupabaseUrl/kSupabaseAnonKey в lib/main.dart.'),
              SizedBox(height: 24),
              Text('Подсказка: SQL для таблицы и политик лежит в supabase/setup.sql'),
            ],
          ),
        ),
      ),
    );
  }
}

class ShoppingListApp extends StatelessWidget {
  const ShoppingListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shopping List',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal)),
      home: const ShoppingListPage(),
    );
  }
}

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  final SupabaseClient _client = Supabase.instance.client;
  late final Future<String> _userIdFuture;
  final TextEditingController _inputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _userIdFuture = _ensureAuthAndGetUserId();
  }

  Future<String> _ensureAuthAndGetUserId() async {
    final current = _client.auth.currentUser;
    if (current == null) {
      await _client.auth.signInAnonymously();
    }
    return _client.auth.currentUser!.id;
  }

  Future<void> _addItem(String title, String userId) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    try {
      await _client.from('shopping_items').insert({
        'title': trimmed,
        'is_checked': false,
        'user_id': userId,
      });
      _inputController.clear();
    } catch (e) {
      _showError('Не удалось добавить: $e');
    }
  }

  Future<void> _toggleChecked(String id, bool value) async {
    try {
      await _client.from('shopping_items').update({'is_checked': value}).eq('id', id);
    } catch (e) {
      _showError('Не удалось обновить: $e');
    }
  }

  Future<void> _editTitle(String id, String currentTitle) async {
    final controller = TextEditingController(text: currentTitle);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Редактировать'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Название'),
            onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text.trim()),
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );
    final newTitle = result?.trim();
    if (newTitle == null || newTitle.isEmpty || newTitle == currentTitle) return;
    try {
      await _client.from('shopping_items').update({'title': newTitle}).eq('id', id);
    } catch (e) {
      _showError('Не удалось сохранить: $e');
    }
  }

  Future<void> _deleteItem(String id) async {
    try {
      await _client.from('shopping_items').delete().eq('id', id);
    } catch (e) {
      _showError('Не удалось удалить: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _userIdFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shopping List')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shopping List')),
            body: Center(child: Text('Ошибка аутентификации: ${snapshot.error}')),
          );
        }
        final userId = snapshot.data!;
        final stream = _client
            .from('shopping_items')
            .stream(primaryKey: ['id'])
            .eq('user_id', userId)
            .order('created_at');
        return Scaffold(
          appBar: AppBar(title: const Text('Shopping List')),
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!;
              if (rows.isEmpty) {
                return const Center(child: Text('Пока пусто. Добавьте покупку.'));
              }
              return ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final id = row['id'] as String;
                  final title = (row['title'] as String?) ?? '';
                  final isChecked = (row['is_checked'] as bool?) ?? false;
                  return Dismissible(
                    key: ValueKey(id),
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    secondaryBackground: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _deleteItem(id),
                    child: ListTile(
                      leading: Checkbox(
                        value: isChecked,
                        onChanged: (v) => _toggleChecked(id, v ?? false),
                      ),
                      title: Text(
                        title,
                        style: TextStyle(
                          decoration: isChecked ? TextDecoration.lineThrough : null,
                          color: isChecked ? Colors.grey : null,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _editTitle(id, title),
                        tooltip: 'Редактировать',
                      ),
                      onTap: () => _toggleChecked(id, !isChecked),
                    ),
                  );
                },
              );
            },
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      decoration: const InputDecoration(
                        hintText: 'Новая покупка',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (v) => _addItem(v, userId),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _addItem(_inputController.text, userId),
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }
}
