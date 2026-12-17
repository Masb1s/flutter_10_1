import 'package:flutter/material.dart';
import '../models/book.dart';
import '../repositories/book_repository.dart';
import 'book_form_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final BookRepository _repo = BookRepository();
  final TextEditingController _authorSearchCtrl = TextEditingController();

  List<Book> _books = [];
  Map<String, int> _stats = {'total': 0, 'read': 0, 'unread': 0, 'totalPages': 0};
  bool _loading = true;

  String _authorQuery = '';
  bool? _filterRead;
  String _sortBy = 'addedDate';
  bool _ascending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _authorSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final books = await _repo.getAll(
        authorQuery: _authorQuery,
        isRead: _filterRead,
        sortBy: _sortBy,
        ascending: _ascending,
      );
      final stats = await _repo.getStatistics();
      if (!mounted) return;
      setState(() {
        _books = books;
        _stats = stats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> _toggleRead(Book book) async {
    try {
      await _repo.updateReadStatus(book.id!, !book.isRead);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> _delete(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити книгу?'),
        content: Text('"${book.title}" буде видалено назавжди.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(book.id!);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> _openForm({Book? book}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookFormScreen(book: book)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Моя бібліотека'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'Сортування',
            initialValue: '${_sortBy}_${_ascending ? 'asc' : 'desc'}',
            onSelected: (value) {
              final parts = value.split('_');
              setState(() {
                _sortBy = parts[0];
                _ascending = parts[1] == 'asc';
              });
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'addedDate_desc', child: Text('Новіші спочатку')),
              PopupMenuItem(
                  value: 'addedDate_asc', child: Text('Старіші спочатку')),
              PopupMenuItem(value: 'title_asc', child: Text('Назва A-Я')),
              PopupMenuItem(value: 'title_desc', child: Text('Назва Я-А')),
              PopupMenuItem(value: 'author_asc', child: Text('Автор A-Я')),
              PopupMenuItem(value: 'pages_desc', child: Text('Більше сторінок')),
              PopupMenuItem(value: 'pages_asc', child: Text('Менше сторінок')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatsBar(),
          _buildSearchBar(),
          _buildFilterChips(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _books.isEmpty
                    ? const Center(
                        child: Text('Немає книг. Додайте першу!',
                            style: TextStyle(fontSize: 16)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: _books.length,
                          itemBuilder: (_, i) => _buildBookTile(_books[i]),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Додати книгу'),
      ),
    );
  }

  Widget _buildStatsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem('Всього', _stats['total'].toString(), Icons.library_books),
          _statItem('Прочитано', _stats['read'].toString(), Icons.check_circle),
          _statItem('Не прочитано', _stats['unread'].toString(),
              Icons.hourglass_empty),
          _statItem('Сторінок', _stats['totalPages'].toString(), Icons.menu_book),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _authorSearchCtrl,
        decoration: InputDecoration(
          hintText: 'Пошук за автором...',
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: _authorQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _authorSearchCtrl.clear();
                    setState(() => _authorQuery = '');
                    _load();
                  },
                )
              : null,
        ),
        onChanged: (v) {
          setState(() => _authorQuery = v);
          _load();
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          FilterChip(
            label: const Text('Всі'),
            selected: _filterRead == null,
            onSelected: (_) {
              setState(() => _filterRead = null);
              _load();
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Прочитані'),
            selected: _filterRead == true,
            onSelected: (_) {
              setState(() => _filterRead = true);
              _load();
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Не прочитані'),
            selected: _filterRead == false,
            onSelected: (_) {
              setState(() => _filterRead = false);
              _load();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBookTile(Book book) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: () => _openForm(book: book),
        leading: CircleAvatar(
          backgroundColor: book.isRead
              ? Colors.green.withOpacity(0.2)
              : Colors.orange.withOpacity(0.2),
          child: Icon(
            book.isRead ? Icons.check : Icons.menu_book,
            color: book.isRead ? Colors.green : Colors.orange,
          ),
        ),
        title: Text(
          book.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: book.isRead ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${book.author} · ${book.genre} · ${book.pages} с.'),
            Text(
              'Додано: ${book.addedDate.day.toString().padLeft(2, '0')}.'
              '${book.addedDate.month.toString().padLeft(2, '0')}.'
              '${book.addedDate.year}',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                book.isRead
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: book.isRead ? Colors.green : null,
              ),
              tooltip: book.isRead
                  ? 'Позначити як не прочитану'
                  : 'Позначити як прочитану',
              onPressed: () => _toggleRead(book),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Видалити',
              onPressed: () => _delete(book),
            ),
          ],
        ),
      ),
    );
  }
}