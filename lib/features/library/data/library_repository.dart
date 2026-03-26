import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'book.dart';

final libraryRepositoryProvider = Provider((ref) => LibraryRepository());

class LibraryRepository {
  late Future<Isar> db;

  // Ücretsiz kullanıcılar için kitap limiti
  static const int _hardLimitForFreeUsers = 20;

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

  // --- KİTAP SAYISINI GETİR ---
  Future<int> getBookCount() async {
    final isar = await db;
    return await isar.books.count();
  }

  // --- KİTAP EKLEME LİMİTİ KONTROLÜ (GERİ EKLENDİ) ---
  Future<bool> canAddBook(bool isProUser) async {
    // Eğer kullanıcı Pro ise sınır yok
    if (isProUser) return true;

    // Değilse, mevcut kitap sayısına bak
    final count = await getBookCount();
    return count < _hardLimitForFreeUsers;
  }

  // --- KİTAP EKLEME (YENİ) ---
  Future<void> addBook(Book book) async {
    final isar = await db;
    await isar.writeTxn(() async {
      book.id = Isar.autoIncrement; // Yeni ID oluştur
      await isar.books.put(book);
    });
  }

  // --- KİTAP GÜNCELLEME (MEVCUT) ---
  Future<void> updateBook(Book book) async {
    final isar = await db;
    await isar.writeTxn(() async {
      // ID değiştirmeden sadece veriyi güncelle
      await isar.books.put(book);
    });
  }

  // --- TEK KİTAP SİLME ---
  Future<void> deleteBook(int id) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.books.delete(id);
    });
  }

  // --- ÇOKLU KİTAP SİLME ---
  Future<void> deleteBooks(List<int> ids) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.books.deleteAll(ids);
    });
  }

  // --- KİTAPLARI LİSTELEME / ARAMA ---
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

  // --- ÖDÜNÇ VERİLENLERİ LİSTELEME ---
  Stream<List<Book>> watchLentBooks() async* {
    final isar = await db;
    yield* isar.books
        .filter()
        .isLentEqualTo(true)
        .sortByLentDateDesc()
        .watch(fireImmediately: true);
  }

  // --- YEDEKLEME (JSON DIŞA AKTAR) ---
  Future<String> exportBooksToJson() async {
    final isar = await db;
    final allBooks = await isar.books.where().findAll();
    final List<Map<String, dynamic>> jsonList = allBooks.map((b) => b.toJson()).toList();
    return jsonEncode(jsonList);
  }

  // --- GERİ YÜKLEME (JSON İÇE AKTAR) ---
  Future<int> importBooksFromJson(String jsonString) async {
    final isar = await db;
    final List<dynamic> jsonList = jsonDecode(jsonString);
    int successCount = 0;

    await isar.writeTxn(() async {
      for (var jsonItem in jsonList) {
        try {
          final book = Book.fromJson(jsonItem);
          book.id = Isar.autoIncrement; // Çakışma olmasın diye yeni ID veriyoruz
          await isar.books.put(book);
          successCount++;
        } catch (e) {
          // Hatalı veri varsa atla
        }
      }
    });
    return successCount;
  }
}