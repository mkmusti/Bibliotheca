import 'dart:io';
import 'package:bibliotheca/core/ads/ad_service.dart';
import 'package:bibliotheca/core/pro_status/pro_status_provider.dart';
import 'package:bibliotheca/features/library/data/book_repository.dart';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/add_book_manual_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> with WidgetsBindingObserver {
  final MobileScannerController controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, returnImage: false, torchEnabled: false, autoStart: false);
  final AdService _adService = AdService();

  bool _isPermissionGranted = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeScanner();
    _adService.loadInterstitialAd();
  }

  Future<void> _initializeScanner() async {
    final status = await Permission.camera.request();
    _isPermissionGranted = status == PermissionStatus.granted;

    if (mounted) {
      setState(() {});
      if (_isPermissionGranted) {
        controller.start();
      }
    }
  }

  @override
  void dispose() {
    _adService.dispose();
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.inactive) {
      controller.stop();
    } else if (state == AppLifecycleState.resumed) {
      controller.start();
    }
  }

  // --- REKLAM VE LİMİT KONTROLÜ ---
  Future<bool> _handleLimitAndAds(BuildContext context) async {
    final isPro = ref.read(proStatusProvider);
    final repo = ref.read(libraryRepositoryProvider);

    if (isPro) return true;

    // 1. HORTUM LİMİTİ KONTROLÜ (Çok yüksek limit)
    if (!await repo.canAddBook()) {
      if(context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Maksimum ücretsiz kitap limitine ulaştınız. Lütfen Pro sürümüne geçin.")));
      }
      return false;
    }

    // 2. REKLAM KONTROLÜ (6. kitaptan itibaren her eklemede reklam)
    final totalBookCount = await repo.getBookCount();
    if (totalBookCount >= 5) { // 5 kitap eklendikten sonra (6. kayıt ve sonrası)
      _adService.showInterstitialAd();
      await Future.delayed(const Duration(milliseconds: 500));
    }
    return true;
  }

  // --- BARKOD BULUNDUĞUNDA ---
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final code = barcode.rawValue;
      if (code != null && code.length >= 10) {

        setState(() => _isProcessing = true);
        HapticFeedback.heavyImpact();

        try {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kitap aranıyor: $code...'), duration: const Duration(seconds: 1), backgroundColor: Colors.black87));

          final book = await ref.read(bookRepositoryProvider).getBookByIsbn(code);

          if (!mounted) return;

          if (book != null) {
            _showBookFoundDialog(book);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kitap bulunamadı veya internet yok.')));
            await Future.delayed(const Duration(seconds: 2));
            if (mounted) setState(() => _isProcessing = false);
          }
        } catch (e) {
          debugPrint("Hata: $e");
          if (mounted) setState(() => _isProcessing = false);
        }
        break;
      }
    }
  }

  // --- SONUÇ PENCERESİ (Önizleme ve Kaydetme Mantığı) ---
  void _showBookFoundDialog(Book book) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.65,
        decoration: const BoxDecoration(color: Color(0xFF1E1E1E), borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, color: Colors.grey[700], margin: const EdgeInsets.only(bottom: 20))),

            // --- BİLGİ ÖNİZLEMESİ ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kapak
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: book.coverUrl != null
                      ? CachedNetworkImage(
                    imageUrl: book.coverUrl!,
                    width: 100, height: 150, fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey[800]),
                    errorWidget: (context, url, error) => const Icon(Icons.book, size: 50),
                  )
                      : Container(width: 100, height: 150, color: Colors.grey[800], child: const Icon(Icons.book, size: 50, color: Colors.white54)),
                ),
                const SizedBox(width: 20),
                // Başlık ve Yazar
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, height: 1.2), maxLines: 3, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text(book.author, style: const TextStyle(color: Color(0xFFBB86FC), fontSize: 16)),
                      const SizedBox(height: 8),
                      Text("Yayınevi: ${book.publisher ?? 'Bilinmiyor'}", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(color: Colors.white12),
            const SizedBox(height: 10),

            Expanded(
              child: SingleChildScrollView(
                child: Text(book.description ?? "Özet bilgisi bulunamadı.", style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 14)),
              ),
            ),

            const SizedBox(height: 20),
            // --- KAYDET BUTONU ---
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24), padding: const EdgeInsets.symmetric(vertical: 16)), child: const Text("İptal"))),
                const SizedBox(width: 15),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () async {
                      final repo = ref.read(libraryRepositoryProvider);
                      final isPro = ref.read(proStatusProvider);
                      final totalBookCount = await repo.getBookCount();

                      // 1. LİMİT KONTROLÜ
                      if (!isPro && !await repo.canAddBook()) {
                        if(context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Maksimum ücretsiz kitap limitine ulaştınız. Lütfen Pro sürümüne geçin.")));
                        }
                        return;
                      }

                      // 2. REKLAM KONTROLÜ (6. kitaptan itibaren)
                      if (!isPro && totalBookCount >= 5) {
                        _adService.showInterstitialAd();
                        await Future.delayed(const Duration(milliseconds: 500));
                      }

                      // 3. Kaydetme
                      await repo.addBook(book);

                      // 4. Kapatma
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Row(children: [const Icon(Icons.check_circle, color: Colors.black, size: 28), const SizedBox(width: 12), Expanded(child: Text("'${book.title}' eklendi!", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)))]), backgroundColor: const Color(0xFFBB86FC), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), margin: const EdgeInsets.all(16), duration: const Duration(seconds: 3)),
                      );
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFBB86FC), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: const Text("Kütüphaneye Ekle", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _isProcessing = false);
    });
  }

  // --- BUILD METODU (Tam UI) ---
  @override
  Widget build(BuildContext context) {
    if (!_isPermissionGranted) {
      return Scaffold(backgroundColor: const Color(0xFF121212), body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.no_photography, size: 60, color: Colors.grey), const SizedBox(height: 20), ElevatedButton(onPressed: _initializeScanner, child: const Text("İzin Ver"))])));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. KAMERA
          MobileScanner(controller: controller, onDetect: _onDetect),

          // 2. ODAK ÇERÇEVESİ
          ColorFiltered(
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.6), BlendMode.srcOut),
            child: Stack(
              children: [
                Container(decoration: const BoxDecoration(color: Colors.transparent, backgroundBlendMode: BlendMode.dstIn)),
                Center(child: Container(width: MediaQuery.of(context).size.width * 0.8, height: 150, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)))),
              ],
            ),
          ),

          // 3. UI
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)), child: const Row(children: [Icon(Icons.auto_stories, color: Color(0xFFBB86FC), size: 18), SizedBox(width: 8), Text("Bibliotheca", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])),
                    ],
                  ),
                ),
                const Spacer(),
                const Padding(padding: EdgeInsets.only(bottom: 100), child: Text("Barkodu çerçeveye hizalayın", style: TextStyle(color: Colors.white70, shadows: [Shadow(color: Colors.black, blurRadius: 4)]))),
              ],
            ),
          ),

          // 4. ALT BUTONLAR (MANUEL EKLE & FLAŞ)
          Positioned(
            bottom: 40, left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // SOL: MANUEL EKLE
                FloatingActionButton(
                  heroTag: "manual_btn", backgroundColor: Colors.white24,
                  onPressed: () {
                    controller.stop();
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const AddBookManualScreen())).then((_) => controller.start());
                  },
                  child: const Icon(Icons.edit, color: Colors.white),
                ),
                // SAĞ: FLAŞ
                FloatingActionButton(
                  heroTag: "flash_btn", backgroundColor: Colors.white24,
                  child: ValueListenableBuilder(valueListenable: controller.torchState, builder: (context, state, child) { return Icon(state == TorchState.on ? Icons.flash_on : Icons.flash_off, color: Colors.white);}),
                  onPressed: () => controller.toggleTorch(),
                ),
              ],
            ),
          ),

          if (_isProcessing)
            Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC)))),
        ],
      ),
    );
  }
}