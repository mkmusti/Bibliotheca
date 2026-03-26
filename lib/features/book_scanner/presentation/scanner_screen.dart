import 'dart:async';
import 'package:bibliotheca/core/pro_status/pro_status_provider.dart';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/book_repository.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/add_book_manual_screen.dart';
import 'package:bibliotheca/features/library/presentation/book_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> with WidgetsBindingObserver {
  late MobileScannerController controller;
  bool _isProcessing = false;

  // Çift taramayı önlemek için son taranan kod ve zamanı
  String? _lastScannedCode;
  DateTime? _lastScanTime;

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // Barkod Tespit Edildiğinde Çalışacak Fonksiyon
  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? code = barcode.rawValue;

      if (code == null || code.isEmpty) continue;

      // Çift tarama önleyici (2 saniye içinde aynı kodu tarama)
      if (_lastScannedCode == code &&
          _lastScanTime != null &&
          DateTime.now().difference(_lastScanTime!) < const Duration(seconds: 2)) {
        return;
      }

      _lastScannedCode = code;
      _lastScanTime = DateTime.now();

      // İşlemi başlat
      setState(() => _isProcessing = true);

      await _processBarcode(code);

      // İşlem bitince (Eğer ekran kapanmadıysa)
      if (mounted) {
        setState(() => _isProcessing = false);
      }
      break; // İlk geçerli barkodu al ve çık
    }
  }

  Future<void> _processBarcode(String isbn) async {
    final libraryRepo = ref.read(libraryRepositoryProvider);
    final bookRepo = ref.read(bookRepositoryProvider);

    // 1. KULLANICI PRO MU? (Limit Kontrolü İçin)
    final isPro = ref.read(proStatusProvider);

    // 2. LİMİT KONTROLÜ (isPro parametresi eklendi)
    final canAdd = await libraryRepo.canAddBook(isPro);

    if (!canAdd && mounted) {
      _showLimitDialog();
      return;
    }

    try {
      // 3. API'den Kitabı Çek
      final Book? book = await bookRepo.getBookByIsbn(isbn);

      if (!mounted) return;

      if (book != null) {
        // Kitap bulundu, detayları göstererek onay iste
        _showBookConfirmDialog(book);
      } else {
        // Kitap bulunamadı
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Kitap bulunamadı: $isbn")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hata oluştu: $e")),
      );
    }
  }

  void _showLimitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Limit Aşıldı", style: TextStyle(color: Colors.white)),
        content: const Text("Ücretsiz sürümde kitap ekleme limitine ulaştınız. Devam etmek için Pro sürüme geçin.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tamam")),
        ],
      ),
    );
  }

  void _showBookConfirmDialog(Book book) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (book.coverUrl != null)
                Image.network(book.coverUrl!, height: 150, fit: BoxFit.cover),
              const SizedBox(height: 15),
              Text(book.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              Text(book.author, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("İptal"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFBB86FC), foregroundColor: Colors.black),
                      onPressed: () async {
                        Navigator.pop(ctx); // Dialogu kapat

                        // Kitabı Kaydet
                        await ref.read(libraryRepositoryProvider).addBook(book);

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("${book.title} kütüphaneye eklendi!")),
                          );
                          // Detay sayfasına git ve Scanner ekranını kapat
                          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => BookDetailScreen(book: book)));
                        }
                      },
                      child: const Text("Ekle"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Barkod Tara"),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: controller.torchState,
              builder: (context, state, child) {
                return Icon(state == TorchState.on ? Icons.flash_on : Icons.flash_off, color: Colors.white);
              },
            ),
            onPressed: () => controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),

          // Tarama Çerçevesi
          Center(
            child: Container(
              width: 280,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFBB86FC), width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Manuel Ekle Butonu
          Positioned(
            bottom: 50, left: 0, right: 0,
            child: Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black54,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                onPressed: () {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AddBookManualScreen()));
                },
                icon: const Icon(Icons.edit, color: Colors.white),
                label: const Text("Manuel Ekle", style: TextStyle(color: Colors.white)),
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFFBB86FC)),
              ),
            ),
        ],
      ),
    );
  }
}