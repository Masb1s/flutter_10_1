import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/book.dart';

class BookRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  static const String _table = 'books';

  Future<int> insert(Book book) async {
    try {
      final db = await _dbHelper.database;
      return await db.insert(_table, book.toMap()..remove('id'));
    } catch (e) {
      throw Exception('Не вдалося додати книгу: $e');
    }
  }

  Future<List<Book>> getAll({
    String? authorQuery,
    bool? isRead,
    String sortBy = 'addedDate',
    bool ascending = false,
  }) async {
    try {
      final db = await _dbHelper.database;
      final where = <String>[];
      final args = <Object?>[];

      if (authorQuery != null && authorQuery.trim().isNotEmpty) {
        where.add('author LIKE ?');
        args.add('%${authorQuery.trim()}%');
      }
      if (isRead != null) {
        where.add('isRead = ?');
        args.add(isRead ? 1 : 0);
      }

      final orderDir = ascending ? 'ASC' : 'DESC';
      final allowedSort = {'addedDate', 'title', 'author', 'pages'};
      final orderColumn =
          allowedSort.contains(sortBy) ? sortBy : 'addedDate';

      final maps = await db.query(
        _table,
        where: where.isEmpty ? null : where.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: '$orderColumn $orderDir',
      );
      return maps.map(Book.fromMap).toList();
    } catch (e) {
      throw Exception('Не вдалося отримати книги: $e');
    }
  }

  Future<int> updateReadStatus(int id, bool isRead) async {
    try {
      final db = await _dbHelper.database;
      return await db.update(
        _table,
        {'isRead': isRead ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw Exception('Не вдалося оновити статус: $e');
    }
  }

  Future<int> updateBook(Book book) async {
    try {
      final db = await _dbHelper.database;
      return await db.update(
        _table,
        book.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [book.id],
      );
    } catch (e) {
      throw Exception('Не вдалося оновити книгу: $e');
    }
  }

  Future<int> delete(int id) async {
    try {
      final db = await _dbHelper.database;
      return await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Не вдалося видалити книгу: $e');
    }
  }

  Future<List<String>> getGenres() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery(
          'SELECT DISTINCT genre FROM $_table ORDER BY genre');
      return rows.map((r) => r['genre'] as String).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, int>> getStatistics() async {
    try {
      final db = await _dbHelper.database;
      final total = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM $_table'),
          ) ??
          0;
      final read = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM $_table WHERE isRead = 1'),
          ) ??
          0;
      final totalPages = Sqflite.firstIntValue(
            await db.rawQuery('SELECT SUM(pages) FROM $_table'),
          ) ??
          0;
      return {
        'total': total,
        'read': read,
        'unread': total - read,
        'totalPages': totalPages,
      };
    } catch (e) {
      throw Exception('Не вдалося отримати статистику: $e');
    }
  }
}