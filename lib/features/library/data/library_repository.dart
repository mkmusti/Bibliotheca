import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'book.dart';

final libraryRepositoryProvider = Provider((ref) => LibraryRepository());

class LibraryRepository {
  late Future<Isar> db;

  // NOT: Bu limit, reklam testine izin vermek için çok yüksek ayarlanmıştır.
  // Monetizasyon artık Reklam + Pro Status ile yapılacaktır.
  static const _hardLimitForFreeUsers = 100;

  LibraryRepository() {
    db = _initDb();
  }

  // Veritabanını Başlatma
  Future<Isar> _initDb() async {
    if (Isar.instanceNames.isNotEmpty) {
      return Future.value(Isar.getInstance());
    }
    final dir = await getApplicationDocumentsDirectory();
    return await Isar.open(
      [BookSchema],
      directory: dir.path,
    );
  }

  // --- KİTAP EKLEME ---
  Future<void> addBook(Book book) async {
    final isar = await db;

    await isar.writeTxn(() async {
      book.id = Isar.autoIncrement;
      await isar.books.put(book);
    });
  }

  // --- KİTAP SAYISINI GETİRİR ---
  Future<int> getBookCount() async {
    final isar = await db;
    return await isar.books.count();
  }

  // --- HORTUM LİMİT KONTROLÜ (Çok yüksek bir limit için) ---
  Future<bool> canAddBook() async {
    final count = await getBookCount();
    return count < _hardLimitForFreeUsers;
  }

  // --- TEMEL CRUD VE WATCH İŞLEMLERİ ---

  Future<void> updateBook(Book book) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.books.put(book);
    });
  }

  Future<void> deleteBook(int id) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.books.delete(id);
    });
  }

  Stream<List<Book>> watchBooks(String query) async* {
    final isar = await db;
    if (query.isEmpty) {
      yield* isar.books.where().sortByAddedDateDesc().watch(fireImmediately: true);
    } else {
      yield* isar.books
          .filter()
          .titleContains(query, caseSensitive: false)
          .or()
          .authorContains(query, caseSensitive: false)
          .sortByAddedDateDesc()
          .watch(fireImmediately: true);
    }
  }

  Stream<List<Book>> watchLentBooks() async* {
    final isar = await db;
    yield* isar.books
        .filter()
        .isLentEqualTo(true)
        .sortByLentDateDesc()
        .watch(fireImmediately: true);
  }

  // --- YEDEKLEME (EXPORT) ---
  Future<String> exportBooksToJson() async {
    final isar = await db;
    final allBooks = await isar.books.where().findAll();
    final List<Map<String, dynamic>> jsonList = allBooks.map((b) => b.toJson()).toList();
    return jsonEncode(jsonList);
  }

  // --- GERİ YÜKLEME (IMPORT) ---
  Future<int> importBooksFromJson(String jsonString) async {
    final isar = await db;
    final List<dynamic> jsonList = jsonDecode(jsonString);
    int successCount = 0;

    await isar.writeTxn(() async {
      for (var jsonItem in jsonList) {
        try {
          final book = Book.fromJson(jsonItem);
          book.id = Isar.autoIncrement;
          await isar.books.put(book);
          successCount++;
        } catch (e) {
          print("Import hatası: $e");
        }
      }
    });
    return successCount;
  }

  // --- TOPLU SİLME ---
  Future<void> deleteBooks(List<int> ids) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.books.deleteAll(ids);
    });
  }
}