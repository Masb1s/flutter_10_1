# Практична робота 10 (Частина 1): Книжкова бібліотека

## Варіант: 1

## Technology: SQLite

## Database Schema / Models

### Таблиця `books`

| Поле | Тип | Опис |
|------|-----|------|
| id | INTEGER PRIMARY KEY AUTOINCREMENT | Ідентифікатор книги |
| title | TEXT NOT NULL | Назва книги |
| author | TEXT NOT NULL | Автор |
| pages | INTEGER NOT NULL | Кількість сторінок |
| genre | TEXT NOT NULL | Жанр |
| isRead | INTEGER NOT NULL DEFAULT 0 | 1 - прочитано, 0 - не прочитано |
| addedDate | TEXT NOT NULL | Дата додавання (ISO 8601) |

### Індекси

- `idx_author` - на `books(author)` для швидкого пошуку за автором
- `idx_addedDate` - на `books(addedDate)` для сортування за датою

### Dart-модель

**Book** - `id, title, author, pages, genre, isRead, addedDate`
- методи: `toMap()`, `fromMap()`, `copyWith()`

## Реалізовані функції

- [x] DatabaseHelper (Singleton) з методами `initDB()` і `createDB()`
- [x] Таблиця `books` з індексами на `author` і `addedDate`
- [x] CRUD операції: insert, select all, update, delete
- [x] Оновлення статусу прочитання (`updateReadStatus`)
- [x] Пошук за автором через `LIKE` з wildcards
- [x] Фільтр прочитаних / не прочитаних
- [x] Сортування за датою, назвою, автором, кількістю сторінок (в обох напрямках)
- [x] Комбіновані фільтри (пошук + статус + сортування)
- [x] Статистика: всього / прочитано / не прочитано / загальна кількість сторінок
- [x] Форма додавання і редагування книги з валідацією
- [x] Підказки жанрів через `ActionChip`
- [x] Підтвердження видалення через діалог
- [x] Обробка помилок через `try-catch` + `SnackBar`
- [x] Підтримка `RefreshIndicator` для перезавантаження списку
- [x] Захист від SQL-injection через `whereArgs` і білий список колонок для сортування

## Складні запити / Алгоритми

### 1. Динамічний WHERE з комбінованими фільтрами

Найскладніший запит - `getAll()` у `BookRepository`, де WHERE і порядок сортування будуються динамічно залежно від активних фільтрів:

```dart
Future<List<Book>> getAll({
  String? authorQuery,
  bool? isRead,
  String sortBy = 'addedDate',
  bool ascending = false,
}) async {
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
  final orderColumn = allowedSort.contains(sortBy) ? sortBy : 'addedDate';

  final maps = await db.query(
    'books',
    where: where.isEmpty ? null : where.join(' AND '),
    whereArgs: args.isEmpty ? null : args,
    orderBy: '$orderColumn $orderDir',
  );
  return maps.map(Book.fromMap).toList();
}
```
Параметри передаються через whereArgs - sqflite використовує підготовлені statements, тому SQL-injection неможливий. Для сортування використовується білий список колонок - підставити довільний рядок у SQL не можна.

```sql
SELECT COUNT(*) FROM books;
SELECT COUNT(*) FROM books WHERE isRead = 1;
SELECT SUM(pages) FROM books;
```

Виконується через db.rawQuery і Sqflite.firstIntValue - повертає число, а не список.

```sql
CREATE INDEX idx_author ON books (author);
CREATE INDEX idx_addedDate ON books (addedDate);
```

Індекс idx_author прискорює пошук через LIKE 'prefix%', а idx_addedDate - сортування стрічки за датою.

## Виклики та рішення

### Ініціалізація БД до першого звернення UI
Потрібно гарантувати, що таблиця й індекси створені до того, як екран почне читати дані.
Рішення: у main() викликається await DatabaseHelper.instance.database; перед runApp. Це відкриває БД і виконує onCreate до старту UI.

### Динамічний WHERE з різною кількістю параметрів
Треба підтримати будь-яку комбінацію фільтрів (пошук, статус, сортування) без дублювання SQL.
Рішення: будувати список умов і список аргументів, потім склеювати через AND. Порожній список умов дає null у where - sqflite повертає всі записи.

### Безпека сортування
Колонка сортування не може бути параметром ? у SQL, тому її треба підставляти в рядок.
Рішення: білий список дозволених колонок {'addedDate', 'title', 'author', 'pages'}. Якщо значення не в списку - використовується addedDate. Це унеможливлює SQL-injection через параметр сортування.

### Оновлення статусу прочитання
Треба змінювати лише isRead, не чіпаючи інші поля книги.
Рішення: окремий метод updateReadStatus(id, isRead) з UPDATE books SET isRead = ? WHERE id = ?, а не повне updateBook. Це швидше і не потребує передавати весь об'єкт.

### Обробка помилок БД
Помилки sqflite (наприклад, порушення обмежень, закрита БД) можуть виникнути в будь-якому методі.
Рішення: усі методи репозиторію обгорнуті в try-catch і кидають Exception з описом. UI ловить і показує SnackBar. Додаток не падає.

### Узгодження стану після CRUD
Після insert, update, delete список і статистика мають оновитися.
Рішення: після кожної операції викликається _load(), який паралельно читає getAll() і getStatistics(). RefreshIndicator дозволяє оновити вручну.

# Декларація використання ШІ

Під час виконання роботи використано інструмент Deepseek
Мета: отримати структуру проєкту, схему БД і шаблони SQL-запитів.
Промпт: "Створи Flutter-додаток за варіантом 1 практичної роботи 10 (Частина 1): Книжкова бібліотека на SQLite."
Згенерований код перевірено, запущено локально, виправлено помилки (валідація форми, білий список колонок для сортування, обробка помилок транзакцій і БД), після чого додано CRUD, пошуком за автором, фільтром прочитаних, сортуванням і статистикою.