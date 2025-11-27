import 'dart:io';
import 'package:bibliotheca/core/ads/ad_banner_widget.dart';
import 'package:bibliotheca/features/book_scanner/presentation/scanner_screen.dart';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/about_screen.dart';
import 'package:bibliotheca/features/library/presentation/book_detail_screen.dart';
import 'package:bibliotheca/features/library/presentation/lent_books_screen.dart';
import 'package:bibliotheca/features/library/presentation/settings_screen.dart';
import 'package:bibliotheca/features/library/presentation/statistics_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final searchQueryProvider = StateProvider<String>((ref) => "");

final libraryStreamProvider = StreamProvider<List<Book>>((ref) async* {
  final repository = ref.read(libraryRepositoryProvider);
  final query = ref.watch(searchQueryProvider);
  yield* repository.watchBooks(query);
});

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

  // --- ÇOKLU SEÇİM STATE'LERİ ---
  bool _isSelectionMode = false;
  final Set<int> _selectedIds = {}; // Seçilen kitapların ID'leri

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Seçim Modunu Kapat
  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  // Kitap Seç/Kaldır
  void _toggleSelection(int bookId) {
    setState(() {
      if (_selectedIds.contains(bookId)) {
        _selectedIds.remove(bookId);
        // Son kitap da seçimi kaldırırsa moddan çık
        if (_selectedIds.isEmpty) _exitSelectionMode();
      } else {
        _selectedIds.add(bookId);
      }
    });
  }

  // Seçilenleri Sil
  void _deleteSelectedBooks() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text("${_selectedIds.length} Kitap Silinecek", style: const TextStyle(color: Colors.white)),
        content: const Text("Bu işlem geri alınamaz. Emin misiniz?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              // Silme işlemi
              await ref.read(libraryRepositoryProvider).deleteBooks(_selectedIds.toList());
              if (mounted) Navigator.pop(ctx); // Dialogu kapat
              _exitSelectionMode(); // Moddan çık
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kitaplar silindi.")));
            },
            child: const Text("Sil", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booksAsync = ref.watch(libraryStreamProvider);
    final isSearching = ref.watch(searchQueryProvider).isNotEmpty || _searchController.text.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      bottomNavigationBar: const AdBannerWidget(),

      // --- APP BAR (Seçim moduna göre değişir) ---
      appBar: _isSelectionMode
          ? AppBar(
        backgroundColor: const Color(0xFF2C2C2C),
        leading: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: _exitSelectionMode),
        title: Text("${_selectedIds.length} Seçildi", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.redAccent),
            onPressed: _deleteSelectedBooks,
          )
        ],
      )
          : AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: isSearching
            ? TextField(
          controller: _searchController, autofocus: true, style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: "Kitap Ara...", hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none),
          onChanged: (value) => ref.read(searchQueryProvider.notifier).state = value,
        )
            : const Row(children: [Text("Kütüphanem", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white))]),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search, color: Colors.white70),
            onPressed: () {
              if (isSearching) { _searchController.clear(); ref.read(searchQueryProvider.notifier).state = ""; }
              else { ref.read(searchQueryProvider.notifier).state = " "; }
            },
          ),
        ],
      ),

      drawer: _isSelectionMode ? null : _buildDrawer(context), // Seçim modundayken menüyü kapat

      body: booksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC))),
        error: (err, stack) => Center(child: Text('Hata: $err', style: const TextStyle(color: Colors.red))),
        data: (books) {
          if (books.isEmpty) return _buildEmptyState();
          return _buildBookGrid(context, books);
        },
      ),

      floatingActionButton: _isSelectionMode ? null : FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ScannerScreen())),
        backgroundColor: const Color(0xFFBB86FC),
        icon: const Icon(Icons.qr_code_scanner, color: Colors.black),
        label: const Text("Kitap Ekle", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // --- DRAWER (Yan Menü) ---
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF1E1E1E),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF121212), border: Border(bottom: BorderSide(color: Colors.white10))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.auto_stories, size: 50, color: Color(0xFFBB86FC)), SizedBox(height: 10), Text("Bibliotheca", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))]),
          ),
          ListTile(leading: const Icon(Icons.collections_bookmark, color: Colors.white70), title: const Text("Tüm Kitaplar", style: TextStyle(color: Colors.white)), onTap: () => Navigator.pop(context)),
          ListTile(leading: const Icon(Icons.person_remove, color: Colors.redAccent), title: const Text("Dışarıdakiler (Ödünç)", style: TextStyle(color: Colors.redAccent)), onTap: () {Navigator.pop(context);Navigator.push(context, MaterialPageRoute(builder: (context) => const LentBooksScreen()));}),
          ListTile(leading: const Icon(Icons.pie_chart, color: Colors.blueAccent), title: const Text("İstatistikler", style: TextStyle(color: Colors.blueAccent)), onTap: () {Navigator.pop(context);Navigator.push(context, MaterialPageRoute(builder: (context) => const StatisticsScreen()));}),
          const Divider(color: Colors.white10),
          ListTile(leading: const Icon(Icons.settings, color: Colors.white70), title: const Text("Ayarlar ve Yedekleme", style: TextStyle(color: Colors.white)), onTap: () {Navigator.pop(context);Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));}),
          ListTile(leading: const Icon(Icons.info_outline, color: Colors.white70), title: const Text("Hakkında & Yardım", style: TextStyle(color: Colors.white)), onTap: () {Navigator.pop(context);Navigator.push(context, MaterialPageRoute(builder: (context) => const AboutScreen()));}),
          const SizedBox(height: 20),
          const Center(child: Text("v1.0.0", style: TextStyle(color: Colors.white24, fontSize: 10))),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildBookGrid(BuildContext context, List<Book> books) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.60, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemCount: books.length,
      itemBuilder: (context, index) => _buildBookCard(context, books[index]),
    );
  }

  // --- KİTAP KARTI (GÜNCELLENDİ) ---
  Widget _buildBookCard(BuildContext context, Book book) {
    final isSelected = _selectedIds.contains(book.id);

    return GestureDetector(
      onLongPress: () {
        // Uzun basınca seçim modunu başlat ve bu kitabı seç
        setState(() {
          _isSelectionMode = true;
          _selectedIds.add(book.id);
        });
      },
      onTap: () {
        if (_isSelectionMode) {
          // Seçim modundaysak seç/kaldır
          _toggleSelection(book.id);
        } else {
          // Normal moddaysa detaya git
          Navigator.push(context, MaterialPageRoute(builder: (context) => BookDetailScreen(book: book)));
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                // 1. Asıl Kart Tasarımı
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 5)],
                    border: book.isLent ? Border.all(color: Colors.redAccent.withOpacity(0.6), width: 2) : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: book.coverUrl != null
                        ? (book.coverUrl!.startsWith('http')
                        ? CachedNetworkImage(imageUrl: book.coverUrl!, fit: BoxFit.cover, width: double.infinity, height: double.infinity, placeholder: (context, url) => Container(color: Colors.grey[850]), errorWidget: (context, url, error) => const Center(child: Icon(Icons.book, color: Colors.white24)))
                        : Image.file(File(book.coverUrl!), fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image, color: Colors.white24))))
                        : Container(color: Colors.grey[800], child: const Center(child: Icon(Icons.book, color: Colors.white24))),
                  ),
                ),

                // 2. Ödünç Etiketi
                if (book.isLent)
                  Positioned(bottom: 0, left: 0, right: 0, child: Container(color: Colors.redAccent.withOpacity(0.8), padding: const EdgeInsets.symmetric(vertical: 2), child: const Text("ÖDÜNÇTE", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))),

                // 3. SEÇİM GÖSTERGESİ (CHECKBOX OVERLAY)
                if (_isSelectionMode)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFBB86FC).withOpacity(0.4) : Colors.black.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: isSelected ? Border.all(color: const Color(0xFFBB86FC), width: 3) : null,
                      ),
                      child: isSelected
                          ? const Center(child: Icon(Icons.check_circle, color: Colors.white, size: 40))
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.library_books, size: 60, color: Colors.white12), SizedBox(height: 10), Text("Henüz kitap yok", style: TextStyle(color: Colors.white54))]));
  }
}