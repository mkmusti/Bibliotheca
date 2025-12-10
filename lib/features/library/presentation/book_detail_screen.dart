import 'dart:io';
import 'package:bibliotheca/core/utils/book_cover_img.dart'; // YENİ İMPORT
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:url_launcher/url_launcher.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final Book book;
  const BookDetailScreen({super.key, required this.book});

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> with SingleTickerProviderStateMixin {
  late Book _book;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _tabController = TabController(length: 2, vsync: this);
    // Isar'dan canlı güncellemeleri dinlemek için
    _watchBookUpdates();
  }

  void _watchBookUpdates() async {
    final repo = ref.read(libraryRepositoryProvider);
    final isar = await repo.db;

    // İzleme (stream) sadece belirli bir ID için yapılır
    isar.books.watchObject(widget.book.id).listen((updatedBook) {
      if (updatedBook != null && mounted) {
        setState(() {
          _book = updatedBook;
        });
      }
    });
  }

  void _toggleLentStatus() async {
    _book.isLent = !_book.isLent;
    if (_book.isLent) {
      _book.lentDate = DateTime.now();
      _book.returnDate = null;
      _book.borrowerName = "Geçici İsim"; // TODO: Gerçek ödünç alan ismi alınacak
    } else {
      _book.lentDate = null;
      _book.borrowerName = null;
    }
    await ref.read(libraryRepositoryProvider).updateBook(_book);
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Kitabı Sil", style: TextStyle(color: Colors.white)),
        content: const Text("Bu kitabı kütüphaneden kalıcı olarak silmek istediğinizden emin misiniz?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await ref.read(libraryRepositoryProvider).deleteBook(_book.id);
              if (mounted) {
                Navigator.of(context).pop(); // Dialogu kapat
                Navigator.of(context).pop(); // Detay ekranını kapat
              }
            },
            child: const Text("Sil", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            expandedHeight: 380,
            pinned: true,
            backgroundColor: const Color(0xFF121212),
            actions: [
              IconButton(icon: Icon(_book.isLent ? Icons.person_remove : Icons.person_add, color: _book.isLent ? Colors.redAccent : Colors.white), onPressed: _toggleLentStatus),
              IconButton(icon: const Icon(Icons.delete, color: Colors.white), onPressed: () => _showDeleteConfirmation(context)),
            ],
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              title: Text(_book.title, style: const TextStyle(shadows: [Shadow(color: Colors.black, blurRadius: 3)]), maxLines: 1, overflow: TextOverflow.ellipsis),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // --- YENİ AKILLI RESİM WIDGET'I ---
                  BookCoverImg(
                    url: _book.coverUrl,
                    borderRadius: 0, // AppBar'da köşe yuvarlamaya gerek yok
                  ),
                  // Üzerine hafif karartma (Yazı okunsun diye)
                  Container(color: Colors.black.withOpacity(0.4)),
                ],
              ),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFBB86FC),
              labelColor: const Color(0xFFBB86FC),
              unselectedLabelColor: Colors.white54,
              tabs: const [
                Tab(text: "Genel Bakış"),
                Tab(text: "Alıntılar & Yazar"),
              ],
            ),
          ),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildQuotesAndAuthorTab(),
              ],
            ),
          ),
        ],
      ),
      // Düzenleme butonu
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Kitap düzenleme ekranına yönlendirme
        },
        backgroundColor: const Color(0xFFBB86FC),
        icon: const Icon(Icons.edit, color: Colors.black),
        label: const Text("Düzenle", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // --- TAB İÇERİKLERİ (Kısaltıldı) ---

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Yazar
          Text("Yazar: ${_book.author}", style: const TextStyle(color: Color(0xFFBB86FC), fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          // Derecelendirme (Rating)
          Row(children: List.generate(5, (index) => Icon(index < _book.rating ? Icons.star : Icons.star_border, color: Colors.amber))),
          const SizedBox(height: 20),
          // Özet
          const Text("Özet", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_book.description ?? "Özet bilgisi bulunamadı.", style: const TextStyle(color: Colors.white70, height: 1.5)),
          // Diğer Bilgiler
          const SizedBox(height: 20),
          _buildInfoRow(Icons.bookmark_border, "Durum", _book.readingStatus == 2 ? "Bitti" : _book.readingStatus == 1 ? "Okunuyor" : "Okunacak"),
          _buildInfoRow(Icons.layers, "Sayfa Sayısı", _book.pageCount?.toString() ?? "-"),
          _buildInfoRow(Icons.label, "ISBN", _book.isbn ?? "-"),
          _buildInfoRow(Icons.category, "Tür", _book.genre ?? "-"),
          _buildInfoRow(Icons.location_on, "Raf Konumu", _book.shelfLocation ?? "-"),
          _buildInfoRow(Icons.business, "Yayınevi", _book.publisher ?? "-"),
        ],
      ),
    );
  }

  Widget _buildQuotesAndAuthorTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // YAZAR BİYOGRAFİSİ
          const Text("Yazar Biyografisi", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_book.authorBio ?? "Yazar biyografisi mevcut değil.", style: const TextStyle(color: Colors.white70, height: 1.5)),
          if (_book.authorWikiUrl != null)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: TextButton.icon(
                onPressed: () async {
                  final url = Uri.parse(_book.authorWikiUrl!);
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                },
                icon: const Icon(Icons.public, size: 18),
                label: const Text("Wikipedia'da Aç"),
              ),
            ),

          const Divider(color: Colors.white12, height: 40),

          // ALINTILAR
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Alıntılar", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () { /* TODO: Alıntı Ekleme Ekranı */ }, icon: const Icon(Icons.add_box, color: Color(0xFFBB86FC))),
            ],
          ),
          if (_book.quotes == null || _book.quotes!.isEmpty)
            const Padding(padding: EdgeInsets.only(top: 10), child: Text("Bu kitap için henüz alıntı eklenmedi.", style: TextStyle(color: Colors.white54))),

          if (_book.quotes != null)
            ..._book.quotes!.map((quote) => Card(
              color: const Color(0xFF1E1E1E),
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("“${quote.text}”", style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic)),
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.bottomRight, child: Text("s. ${quote.page ?? '-'}", style: const TextStyle(color: Colors.white54, fontSize: 12))),
                  ],
                ),
              ),
            )).toList(),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(width: 10),
          Text("$title:", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(width: 5),
          Expanded(child: Text(value, style: const TextStyle(color: Colors.white70))),
        ],
      ),
    );
  }
}