import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/book.dart';
import '../repositories/book_repository.dart';

class BookFormScreen extends StatefulWidget {
  final Book? book;
  const BookFormScreen({super.key, this.book});

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _pagesCtrl = TextEditingController();
  final _genreCtrl = TextEditingController();

  bool _isRead = false;
  bool _saving = false;

  static const List<String> _genreSuggestions = [
    'Фантастика',
    'Детектив',
    'Роман',
    'Наукова література',
    'Історична',
    'Фентезі',
    'Поезія',
    'Дитяча',
    'Біографія',
    'Інше',
  ];

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    if (b != null) {
      _titleCtrl.text = b.title;
      _authorCtrl.text = b.author;
      _pagesCtrl.text = b.pages.toString();
      _genreCtrl.text = b.genre;
      _isRead = b.isRead;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _pagesCtrl.dispose();
    _genreCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = BookRepository();
      final now = DateTime.now();
      final book = Book(
        id: widget.book?.id,
        title: _titleCtrl.text.trim(),
        author: _authorCtrl.text.trim(),
        pages: int.parse(_pagesCtrl.text.trim()),
        genre: _genreCtrl.text.trim(),
        isRead: _isRead,
        addedDate: widget.book?.addedDate ?? now,
      );
      if (book.id == null) {
        await repo.insert(book);
      } else {
        await repo.updateBook(book);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book == null ? 'Нова книга' : 'Редагувати книгу'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Назва',
                prefixIcon: Icon(Icons.book),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Введіть назву'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _authorCtrl,
              decoration: const InputDecoration(
                labelText: 'Автор',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Введіть автора'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pagesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Кількість сторінок',
                prefixIcon: Icon(Icons.menu_book),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Введіть кількість';
                final n = int.tryParse(v.trim());
                if (n == null || n <= 0) return 'Має бути > 0';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _genreCtrl,
              decoration: const InputDecoration(
                labelText: 'Жанр',
                prefixIcon: Icon(Icons.category),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Введіть жанр'
                  : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _genreSuggestions.map((g) {
                return ActionChip(
                  label: Text(g),
                  onPressed: () => _genreCtrl.text = g,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Прочитано'),
              value: _isRead,
              onChanged: (v) => setState(() => _isRead = v),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(widget.book == null ? 'Додати' : 'Зберегти'),
            ),
          ],
        ),
      ),
    );
  }
}