import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'book.dart';

final bookRepositoryProvider = Provider((ref) => BookRepository());

class BookRepository {
  final Dio _dio = Dio();

  // --- ANA FONKSİYON ---
  Future<Book?> getBookByIsbn(String isbn) async {
    try {
      final url = 'https://www.googleapis.com/books/v1/volumes?q=isbn:$isbn';
      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        final data = response.data;

        if (data['totalItems'] == 0 || data['items'] == null) {
          debugPrint('Kitap bulunamadı: $isbn');
          return null;
        }

        final volumeInfo = data['items'][0]['volumeInfo'];

        // Yazar ismini al
        String authorName =
            (volumeInfo['authors'] as List?)?.first.toString() ??
                'Bilinmeyen Yazar';

        // --- WIKIPEDIA SORGUSU ---
        // Yazarı bulduk, şimdi hakkında bilgi (Bio ve Link) çekelim
        Map<String, String>? wikiData;
        if (authorName != 'Bilinmeyen Yazar') {
          wikiData = await _getAuthorFromWiki(authorName);
        }

        // Tür Çevirisi
        String extractedGenre = "Diğer";
        if (volumeInfo['categories'] != null) {
          final cats = volumeInfo['categories'] as List;
          if (cats.isNotEmpty)
            extractedGenre = _translateGenre(cats.first.toString());
        }

        final book = Book()
          ..isbn = isbn
          ..title = volumeInfo['title'] ?? 'Bilinmeyen Kitap'
          ..author = authorName
          ..description = volumeInfo['description'] ?? 'Özet bulunamadı.'
          ..pageCount = volumeInfo['pageCount'] ?? 0
          ..coverUrl = volumeInfo['imageLinks']?['thumbnail']
              ?.toString()
              .replaceAll('http://', 'https://')
          ..genre = extractedGenre
          ..publisher = volumeInfo['publisher']
          ..topic = null
          ..shortSummary = null

          // WIKI VERİLERİNİ DOLDURUYORUZ
          ..authorBio = wikiData?['bio'] // Gelen bio
          ..authorWikiUrl = wikiData?['url'] // Gelen link
          ..addedDate = DateTime.now();

        return book;
      }
    } catch (e) {
      debugPrint('API Hatası: $e');
    }
    return null;
  }

  // --- WIKIPEDIA'DAN YAZAR ÇEKEN YENİ FONKSİYON ---
  Future<Map<String, String>?> _getAuthorFromWiki(String authorName) async {
    try {
      // Wikipedia API (Özet servisi)
      // İsmi URL uyumlu hale getir (Boşlukları kodla vb.)
      final encodedName = Uri.encodeComponent(authorName);
      final url =
          'https://tr.wikipedia.org/api/rest_v1/page/summary/$encodedName';

      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        final data = response.data;
        // 'extract' alanı özet metni, 'content_urls' sayfa linkidir.
        if (data['type'] == 'standard') {
          // Sayfa bulunduysa
          return {
            'bio': data['extract'],
            'url': data['content_urls']['mobile']['page']
          };
        }
      }
    } catch (e) {
      // Yazar bulunamazsa sessizce geç
      debugPrint("Wiki Hatası ($authorName): $e");
    }
    return null;
  }

  // Basit Çeviri Fonksiyonu
  String _translateGenre(String englishGenre) {
    final lower = englishGenre.toLowerCase();
    if (lower.contains('fiction')) return 'Roman / Kurgu';
    if (lower.contains('science')) return 'Bilim';
    if (lower.contains('history')) return 'Tarih';
    if (lower.contains('biography')) return 'Biyografi';
    if (lower.contains('philosophy')) return 'Felsefe';
    if (lower.contains('psychology')) return 'Psikoloji';
    if (lower.contains('poetry')) return 'Şiir';
    if (lower.contains('drama')) return 'Tiyatro';
    if (lower.contains('religion')) return 'Din / İnanç';
    if (lower.contains('business')) return 'İş Dünyası';
    if (lower.contains('technology')) return 'Teknoloji';
    if (lower.contains('travel')) return 'Gezi';
    if (lower.contains('cooking')) return 'Yemek';
    if (lower.contains('health')) return 'Sağlık';

    return englishGenre; // Tanımazsa olduğu gibi (İngilizce) bırak
  }
}
