import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/quote_scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AddQuoteScreen extends ConsumerStatefulWidget {
  final Book book;
  const AddQuoteScreen({super.key, required this.book});

  @override
  ConsumerState<AddQuoteScreen> createState() => _AddQuoteScreenState();
}

class _AddQuoteScreenState extends ConsumerState<AddQuoteScreen> {
  final _quoteController = TextEditingController();
  final _pageController = TextEditingController();

  @override
  void dispose() {
    _quoteController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // Scanner Ekranını Aç ve Sonucu Al
  void _openScanner() async {
    // QuoteScannerScreen'den dönen metni bekle
    final scannedText = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const QuoteScannerScreen()),
    );

    if (scannedText != null && scannedText.isNotEmpty) {
      setState(() {
        // Mevcut metnin sonuna ekle (kullanıcı parça parça çekebilir)
        if (_quoteController.text.isNotEmpty) {
          _quoteController.text += "\n\n$scannedText";
        } else {
          _quoteController.text = scannedText;
        }
      });
    }
  }

  void _saveQuote() async {
    if (_quoteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Pasaj metni boş olamaz.")));
      return;
    }

    // Yeni Alıntı Oluştur
    final newQuote = Quote()
      ..text = _quoteController.text.trim()
      ..page = _pageController.text.trim()
      ..date = DateTime.now();

    // Kitabın mevcut alıntı listesini al, yoksa boş liste oluştur
    // List.from kullanıyoruz ki yeni referans oluşsun, Isar hata vermesin.
    final currentQuotes = List<Quote>.from(widget.book.quotes ?? []);
    currentQuotes.add(newQuote);

    // Kitabı güncelle
    widget.book.quotes = currentQuotes;

    // --- KRİTİK DÜZELTME BURADA YAPILDI ---
    // Eskiden: repository.addBook(book) -> Yeni ID verip kopya oluşturuyordu.
    // Şimdi: repository.updateBook(book) -> Mevcut ID'yi koruyup güncelliyor.
    await ref.read(libraryRepositoryProvider).updateBook(widget.book);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Pasaj başarıyla eklendi!"),
            backgroundColor: Color(0xFFBB86FC),
            behavior: SnackBarBehavior.floating,
          )
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Pasaj Ekle"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Metin Alanı
            Expanded(
              child: TextFormField(
                controller: _quoteController,
                maxLines: null,
                expands: true, // Alanı dikeyde doldurur
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Pasajı buraya yazın veya kamerayla tarayın...",
                  hintStyle: const TextStyle(color: Colors.white24),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Sayfa Numarası ve Kamera Butonu
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pageController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Sayfa No",
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white10,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Kamera Butonu
                SizedBox(
                  height: 55,
                  width: 55,
                  child: FloatingActionButton(
                    heroTag: "scan_quote_btn",
                    backgroundColor: Colors.white24,
                    elevation: 0,
                    onPressed: _openScanner,
                    child: const Icon(Icons.document_scanner, color: Color(0xFFBB86FC)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Kaydet Butonu
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFBB86FC),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                onPressed: _saveQuote,
                child: const Text("PASAJI KAYDET",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}