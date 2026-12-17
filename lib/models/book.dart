class Book {
  final int? id;
  final String title;
  final String author;
  final int pages;
  final String genre;
  final bool isRead;
  final DateTime addedDate;

  Book({
    this.id,
    required this.title,
    required this.author,
    required this.pages,
    required this.genre,
    required this.isRead,
    required this.addedDate,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'author': author,
        'pages': pages,
        'genre': genre,
        'isRead': isRead ? 1 : 0,
        'addedDate': addedDate.toIso8601String(),
      };

  factory Book.fromMap(Map<String, dynamic> m) => Book(
        id: m['id'] as int?,
        title: m['title'] as String? ?? '',
        author: m['author'] as String? ?? '',
        pages: m['pages'] as int? ?? 0,
        genre: m['genre'] as String? ?? '',
        isRead: (m['isRead'] as int? ?? 0) == 1,
        addedDate: DateTime.parse(m['addedDate'] as String),
      );

  Book copyWith({
    int? id,
    String? title,
    String? author,
    int? pages,
    String? genre,
    bool? isRead,
    DateTime? addedDate,
  }) =>
      Book(
        id: id ?? this.id,
        title: title ?? this.title,
        author: author ?? this.author,
        pages: pages ?? this.pages,
        genre: genre ?? this.genre,
        isRead: isRead ?? this.isRead,
        addedDate: addedDate ?? this.addedDate,
      );
}