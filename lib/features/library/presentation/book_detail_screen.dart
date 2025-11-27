import 'dart:io'; // Yerel resimleri göstermek için şart
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/quote_scanner_screen.dart'; // Alıntı Tarama Ekranı
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final Book book;
  const BookDetailScreen({super.key, required this.book});

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen>
    with SingleTickerProviderStateMixin {
  late Book _book;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _book = widget.book;

    // 2 Sekmeli yapı (Genel Bakış - Alıntılar)
    _tabController = TabController(length: 2, vsync: this);

    // Sekme değişince FAB (Buton) görünsün/gizlensin diye dinliyoruz
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- ANA GÜNCELLEME FONKSİYONU ---
  void _updateBookData() async {
    await ref.read(libraryRepositoryProvider).updateBook(_book);
    if (mounted) setState(() {});
  }

  // --- ALINTI EKLEME ---
  void _addQuote() async {
    // 1. Scanner'ı aç ve sonucu bekle
    final scannedText = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QuoteScannerScreen()),
    );

    // 2. Metin geldiyse listeye ekle ve kaydet
    if (scannedText != null && scannedText is String) {
      final newQuote = Quote()
        ..text = scannedText
        ..date = DateTime.now();

      // Liste boşsa başlat
      _book.quotes ??= [];
      _book.quotes!.add(newQuote);

      _updateBookData();

      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Alıntı kaydedildi!")));
    }
  }

  // --- ÖDÜNÇ VERME İŞLEMLERİ ---
  void _showLendDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Kitabı Ödünç Ver",
            style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: nameController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Örn: Ahmet Yılmaz",
            hintStyle: TextStyle(color: Colors.white30),
            filled: true,
            fillColor: Colors.black26,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFBB86FC)),
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                _book.isLent = true;
                _book.borrowerName = nameController.text;
                _book.lentDate = DateTime.now();
                _updateBookData();
                Navigator.pop(context);
              }
            },
            child:
                const Text("Ödünç Ver", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _returnBook() {
    _book.isLent = false;
    _book.borrowerName = null;
    _book.lentDate = null;
    _updateBookData();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Kitap iade alındı."), backgroundColor: Colors.green));
  }

  // --- RAF KONUMU ---
  void _showLocationDialog() {
    final locController = TextEditingController(text: _book.shelfLocation);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Raf Konumu", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: locController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Örn: Salon, 3. Raf",
            hintStyle: TextStyle(color: Colors.white30),
            filled: true,
            fillColor: Colors.black26,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFBB86FC)),
            onPressed: () {
              _book.shelfLocation = locController.text;
              _updateBookData();
              Navigator.pop(context);
            },
            child: const Text("Kaydet", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  // --- SİLME ---
  void _deleteBook() async {
    await ref.read(libraryRepositoryProvider).deleteBook(_book.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      // Sadece 2. Sekmedeyken (Alıntılar) butonu göster
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: _addQuote,
              backgroundColor: const Color(0xFFBB86FC),
              icon: const Icon(Icons.document_scanner, color: Colors.black),
              label: const Text("Alıntı Tara",
                  style: TextStyle(
                      color: Colors.black, fontWeight: FontWeight.bold)),
            )
          : null,

      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 380,
              pinned: true,
              backgroundColor: const Color(0xFF121212),
              flexibleSpace: FlexibleSpaceBar(
                background: _book.coverUrl != null
                    ? (_book.coverUrl!.startsWith('http')
                        ? CachedNetworkImage(
                            imageUrl: _book.coverUrl!,
                            fit: BoxFit.cover,
                            color: Colors.black.withOpacity(0.4),
                            colorBlendMode: BlendMode.darken,
                          )
                        : Image.file(
                            File(_book.coverUrl!),
                            fit: BoxFit.cover,
                            color: Colors.black.withOpacity(0.4),
                            colorBlendMode: BlendMode.darken,
                          ))
                    : Container(color: Colors.grey[900]),
              ),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: const Color(0xFFBB86FC),
                labelColor: const Color(0xFFBB86FC),
                unselectedLabelColor: Colors.white54,
                tabs: const [
                  Tab(text: "Genel Bakış"),
                  Tab(text: "Alıntılar"),
                ],
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // ==========================================
            // 1. SEKME: GENEL BAKIŞ (Tüm Bilgiler)
            // ==========================================
            SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Başlık ve Yazar
                  Text(_book.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_book.author,
                      style: const TextStyle(
                          color: Color(0xFFBB86FC), fontSize: 18)),

                  const SizedBox(height: 20),

                  // Yayınevi ve Sayfa Şeridi
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Icon(Icons.business,
                                  color: Colors.white54, size: 20),
                              const SizedBox(height: 4),
                              Text(_book.publisher ?? "Bilinmiyor",
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                              const Text("Yayınevi",
                                  style: TextStyle(
                                      color: Colors.white30, fontSize: 10)),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 30, color: Colors.white10),
                        Expanded(
                          child: Column(
                            children: [
                              const Icon(Icons.format_list_numbered,
                                  color: Colors.white54, size: 20),
                              const SizedBox(height: 4),
                              Text("${_book.pageCount ?? 0}",
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                              const Text("Sayfa",
                                  style: TextStyle(
                                      color: Colors.white30, fontSize: 10)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Etiketler (Tür, Konu)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_book.genre != null && _book.genre!.isNotEmpty)
                        _buildTag(Icons.category, _book.genre!,
                            const Color(0xFFBB86FC)),
                      if (_book.topic != null && _book.topic!.isNotEmpty)
                        _buildTag(Icons.tag, _book.topic!, Colors.tealAccent),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Kısa Özet Kartı
                  if (_book.shortSummary != null &&
                      _book.shortSummary!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        border: const Border(
                            left:
                                BorderSide(color: Color(0xFFBB86FC), width: 4)),
                        borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("BİR BAKIŞTA",
                              style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(_book.shortSummary!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),

                  // Kişisel Kontrol Paneli (Puan, Durum, Konum)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 10)
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatusOption(
                                0, "Okunacak", Icons.bookmark_border),
                            _buildStatusOption(1, "Okunuyor", Icons.menu_book),
                            _buildStatusOption(
                                2, "Bitti", Icons.check_circle_outline),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 30),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Puanım",
                                      style: TextStyle(
                                          color: Colors.white54, fontSize: 12)),
                                  Row(
                                    children: List.generate(5, (index) {
                                      return InkWell(
                                        onTap: () {
                                          _book.rating = index + 1.0;
                                          _updateBookData();
                                        },
                                        child: Icon(
                                          index < _book.rating
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.amber,
                                          size: 30,
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: InkWell(
                                onTap: _showLocationDialog,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text("Raf Konumu",
                                        style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        const Icon(Icons.location_on,
                                            color: Color(0xFFBB86FC), size: 16),
                                        const SizedBox(width: 4),
                                        Flexible(
                                            child: Text(
                                                _book.shelfLocation ??
                                                    "Belirtilmedi",
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.bold),
                                                overflow:
                                                    TextOverflow.ellipsis)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Ödünç Kartı
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _book.isLent
                          ? const Color(0xFF332020)
                          : const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: _book.isLent
                              ? Colors.redAccent.withOpacity(0.5)
                              : Colors.white10),
                    ),
                    child: Row(
                      children: [
                        Icon(_book.isLent ? Icons.person_remove : Icons.shelves,
                            color: _book.isLent
                                ? Colors.redAccent
                                : Colors.greenAccent,
                            size: 30),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  _book.isLent
                                      ? "Ödünç Verildi"
                                      : "Rafta Mevcut",
                                  style: TextStyle(
                                      color: _book.isLent
                                          ? Colors.redAccent
                                          : Colors.greenAccent,
                                      fontWeight: FontWeight.bold)),
                              if (_book.isLent)
                                Text(
                                    "${_book.borrowerName} • ${dateFormat.format(_book.lentDate!)}",
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed:
                              _book.isLent ? _returnBook : _showLendDialog,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _book.isLent
                                  ? Colors.white10
                                  : const Color(0xFFBB86FC),
                              foregroundColor:
                                  _book.isLent ? Colors.white : Colors.black),
                          child: Text(_book.isLent ? "İade Al" : "Ödünç Ver"),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Uzun Özet
                  const Text("Özet",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18)),
                  const SizedBox(height: 10),
                  Text(_book.description ?? "Açıklama yok.",
                      style: const TextStyle(
                          color: Colors.white70, height: 1.6, fontSize: 15)),

                  const SizedBox(height: 30),

                  // Yazar Biyografisi
                  if (_book.authorBio != null &&
                      _book.authorBio!.isNotEmpty) ...[
                    const Text("Yazar Hakkında",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: const Color(0xFF2C2C2C),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFFBB86FC).withOpacity(0.3))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                  backgroundColor: const Color(0xFFBB86FC),
                                  child: Text(_book.author[0].toUpperCase(),
                                      style: const TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold))),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Text(_book.author,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold))),
                            ],
                          ),
                          const Divider(color: Colors.white10, height: 20),

                          // Biyografi Metni
                          Text(_book.authorBio!,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontStyle: FontStyle.italic,
                                  height: 1.4)),

                          // DEVAMI LİNKİ (Varsa Göster)
                          if (_book.authorWikiUrl != null) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: InkWell(
                                onTap: () async {
                                  final uri = Uri.parse(_book.authorWikiUrl!);
                                  try {
                                    // canLaunchUrl kontrolünü kaldırdık, direkt açmayı deniyoruz.
                                    // mode: LaunchMode.externalApplication -> Mutlaka Chrome/Tarayıcıda aç demektir.
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  } catch (e) {
                                    debugPrint("Link açılamadı: $e");
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Link açılamadı.")),
                                      );
                                    }
                                  }
                                },
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text("Wikipedia'da Devamını Oku",
                                        style: TextStyle(
                                            color: Color(0xFFBB86FC),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                    Icon(Icons.arrow_forward_ios,
                                        size: 10, color: Color(0xFFBB86FC))
                                  ],
                                ),
                              ),
                            )
                          ]
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],

                  // Silme Butonu
                  Center(
                    child: TextButton.icon(
                      onPressed: _deleteBook,
                      icon: const Icon(Icons.delete, color: Colors.red),
                      label: const Text("Kitabı Kütüphaneden Sil",
                          style: TextStyle(color: Colors.red)),
                    ),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),

            // ==========================================
            // 2. SEKME: ALINTILAR (Quotes)
            // ==========================================
            _book.quotes == null || _book.quotes!.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.format_quote,
                            size: 60, color: Colors.white.withOpacity(0.1)),
                        const SizedBox(height: 10),
                        const Text("Henüz alıntı eklenmedi.",
                            style: TextStyle(color: Colors.white54)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _book.quotes!.length,
                    itemBuilder: (context, index) {
                      final quote = _book.quotes![index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(12),
                          border: Border(
                              left: BorderSide(
                                  color:
                                      const Color(0xFFBB86FC).withOpacity(0.5),
                                  width: 4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.format_quote,
                                color: Color(0xFFBB86FC), size: 20),
                            const SizedBox(height: 8),
                            Text(
                              quote.text ?? "",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  height: 1.5,
                                  fontStyle: FontStyle.italic),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              quote.date != null
                                  ? DateFormat('dd MMM yyyy')
                                      .format(quote.date!)
                                  : "",
                              style: const TextStyle(
                                  color: Colors.white30, fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  // --- YARDIMCI WIDGET'LAR ---
  Widget _buildTag(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatusOption(int statusIndex, String label, IconData icon) {
    final isSelected = _book.readingStatus == statusIndex;
    return GestureDetector(
      onTap: () {
        _book.readingStatus = statusIndex;
        _updateBookData();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFBB86FC) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? const Color(0xFFBB86FC) : Colors.white24),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16, color: isSelected ? Colors.black : Colors.white54),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: isSelected ? Colors.black : Colors.white54,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
