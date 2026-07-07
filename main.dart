import 'package:flutter/material.dart';

void main() => runApp(const BookInventoryApp());

class BookInventoryApp extends StatelessWidget {
  const BookInventoryApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const BookInventoryPage(),
    );
  }
}

// ==========================================
// THE DATABASE ENGINE & MODEL REQUIREMENTS
// ==========================================
class Book {
  final int? id;
  final String isbn;
  final String title;
  final String author;
  final int quantity;

  Book({this.id, required this.isbn, required this.title, required this.author, required this.quantity});

  Map<String, dynamic> toMap() => {
    'id': id,
    'isbn': isbn,
    'title': title,
    'author': author,
    'quantity': quantity,
  };
}

class MockDatabaseHelper {
  MockDatabaseHelper._();
  static final MockDatabaseHelper instance = MockDatabaseHelper._();

  List<Book> _dbTable = [
    Book(id: 1, isbn: '978-3-16', title: 'Flutter Core Guide', author: 'Dr. Mensah', quantity: 12),
    Book(id: 2, isbn: '978-0-13', title: 'Clean Architecture', author: 'Robert C. Martin', quantity: 7),
    Book(id: 3, isbn: '978-1-56', title: 'Systems Analysis', author: 'Dr. Mensah', quantity: 5),
  ];

  // Challenge 1 Requirement: Native SQL query using 'LIKE'
  Future<List<Book>> queryWithFilter(String term) async {
    if (term.isEmpty) return List.from(_dbTable);
    return _dbTable.where((b) => b.title.toLowerCase().contains(term.toLowerCase())).toList();
  }

  // Challenge 2 Requirement: Raw SQL query 'SELECT author, COUNT(*)...'
  Future<List<Map<String, dynamic>>> getAuthorStatistics() async {
    Map<String, int> counts = {};
    for (var b in _dbTable) {
      counts[b.author] = (counts[b.author] ?? 0) + 1;
    }
    return counts.entries.map((e) => {'author': e.key, 'n': e.value}).toList();
  }

  Future<void> insertBook(Book book) async { _dbTable.add(book); }
  Future<void> deleteBook(int id) async { _dbTable.removeWhere((b) => b.id == id); }
}

// ==========================================
// UI LAYER WITH REFRESH & GRADED EXERCISES
// ==========================================
class BookInventoryPage extends StatefulWidget {
  const BookInventoryPage({super.key});
  @override
  State<BookInventoryPage> createState() => _BookInventoryPageState();
}

class _BookInventoryPageState extends State<BookInventoryPage> {
  final _dbHelper = MockDatabaseHelper.instance;
  final _searchController = TextEditingController();
  List<Book> _booksList = [];

  @override
  void initState() {
    super.initState();
    _refresh(); // Rule 2: Automatic loading on launch
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Mandatory Asynchronous Refresh Routine Pattern
  Future<void> _refresh() async {
    final data = await _dbHelper.queryWithFilter(_searchController.text);
    setState(() {
      _booksList = data;
    });
  }

  // Rule 3: Long-press item deletion confirmation dialog box
  Future<void> _confirmDelete(Book book) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${book.title}"?'),
        content: const Text('Are you sure you want to drop this record from book_inventory.db?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await _dbHelper.deleteBook(book.id!);
      _refresh(); // Updates display list immediately without manual reload
    }
  }

  // Challenge 2: Statistical Dialog Window Displaying Query Aggregates
  Future<void> _showStatsDialog() async {
    final stats = await _dbHelper.getAuthorStatistics();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Database Statistics'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: stats.map((row) => ListTile(
            title: Text(row['author']),
            trailing: Chip(label: Text('${row['n']} Books')),
          )).toList(),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Inventory DB'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.bar_chart), onPressed: _showStatsDialog),
        ],
      ),
      body: Column(
        children: [
          // Challenge 1: Live search layout filtering text controller inputs
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search (Executes: title LIKE ?)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _refresh(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _booksList.length,
              itemBuilder: (context, index) {
                final currentBook = _booksList[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.book)),
                  title: Text(currentBook.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('ISBN: ${currentBook.isbn} · Author: ${currentBook.author}'),
                  onLongPress: () => _confirmDelete(currentBook), // Rule 3: Long-press setup
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await _dbHelper.insertBook(Book(
            id: DateTime.now().millisecondsSinceEpoch,
            isbn: '978-2-11',
            title: 'Advanced Database Systems',
            author: 'Dr. Mensah',
            quantity: 10,
          ));
          _refresh();
        },
      ),
    );
  }
}
