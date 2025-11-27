import 'package:isar/isar.dart';

part 'book.g.dart';

@collection
class Book {
  // BOŞ KURUCU (Gerekirse diye ekleyelim, Book için de garanti olsun)
  Book();

  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value)
  late String title;

  @Index(type: IndexType.value)
  late String author;

  String? isbn;
  String? coverUrl;
  String? description;
  int? pageCount;
  DateTime addedDate = DateTime.now();

  // --- KATEGORİ & ÖZET ---
  String? genre;         // Tür
  String? topic;         // Konu
  String? shortSummary;  // Kısa Özet

  // --- PRO ÖZELLİKLER ---
  String? publisher;     // Yayınevi
  String? authorBio;     // Yazar Biyografisi
  String? authorWikiUrl; // Wikipedia Linki

  // --- KİŞİSEL DENEYİM ---
  int readingStatus = 0; // 0: Okunacak, 1: Okunuyor, 2: Bitti
  double rating = 0.0;   // 1.0 - 5.0 Puan
  String? shelfLocation; // Raf Konumu

  // --- ÖDÜNÇ TAKİP ---
  bool isLent = false;
  String? borrowerName;
  String? borrowerPhone;
  DateTime? lentDate;
  DateTime? returnDate;

  // --- ALINTILAR ---
  List<Quote>? quotes;

  // 1. JSON'a Çevir (Yedekleme)
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'author': author,
      'isbn': isbn,
      'coverUrl': coverUrl,
      'description': description,
      'pageCount': pageCount,
      'genre': genre,
      'topic': topic,
      'shortSummary': shortSummary,
      'publisher': publisher,
      'authorBio': authorBio,
      'authorWikiUrl': authorWikiUrl,
      'readingStatus': readingStatus,
      'rating': rating,
      'shelfLocation': shelfLocation,
      'isLent': isLent,
      'borrowerName': borrowerName,
      'lentDate': lentDate?.toIso8601String(),
      'addedDate': addedDate.toIso8601String(),
      'quotes': quotes?.map((q) => q.toJson()).toList(),
    };
  }

  // 2. JSON'dan Oku (Geri Yükleme)
  factory Book.fromJson(Map<String, dynamic> json) {
    return Book()
      ..title = json['title']
      ..author = json['author']
      ..isbn = json['isbn']
      ..coverUrl = json['coverUrl']
      ..description = json['description']
      ..pageCount = json['pageCount']
      ..genre = json['genre']
      ..topic = json['topic']
      ..shortSummary = json['shortSummary']
      ..publisher = json['publisher']
      ..authorBio = json['authorBio']
      ..authorWikiUrl = json['authorWikiUrl']
      ..readingStatus = json['readingStatus'] ?? 0
      ..rating = (json['rating'] as num?)?.toDouble() ?? 0.0
      ..shelfLocation = json['shelfLocation']
      ..isLent = json['isLent'] ?? false
      ..borrowerName = json['borrowerName']
      ..lentDate = json['lentDate'] != null ? DateTime.parse(json['lentDate']) : null
      ..addedDate = json['addedDate'] != null ? DateTime.parse(json['addedDate']) : DateTime.now()
      ..quotes = (json['quotes'] as List?)?.map((q) => Quote.fromJson(q)).toList();
  }
}

// ALINTI MODELİ
@embedded
class Quote {
  // İŞTE EKSİK OLAN VE HATAYI ÇÖZEN SATIR BU:
  Quote();

  String? text;
  String? page;
  DateTime? date;

  Map<String, dynamic> toJson() => {
    'text': text,
    'page': page,
    'date': date?.toIso8601String(),
  };

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote()
      ..text = json['text']
      ..page = json['page']
      ..date = json['date'] != null ? DateTime.parse(json['date']) : null;
  }
}