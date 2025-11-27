import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/presentation/library_screen.dart'; // StreamProvider'ı buradan alıyoruz
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Tüm kitapları dinliyoruz
    final booksAsync = ref.watch(libraryStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Kütüphane Analizi"),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: booksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC))),
        error: (err, stack) => Center(child: Text("Hata: $err")),
        data: (books) {
          if (books.isEmpty) {
            return const Center(child: Text("Henüz analiz edilecek veri yok.", style: TextStyle(color: Colors.white54)));
          }
          return _buildDashboard(context, books);
        },
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, List<Book> books) {
    // --- HESAPLAMALAR ---
    final totalBooks = books.length;
    // Toplam sayfa sayısını hesapla
    final totalPages = books.fold<int>(0, (sum, book) => sum + (book.pageCount ?? 0));

    // Okuma Durumu Sayıları
    final toReadCount = books.where((b) => b.readingStatus == 0).length;
    final readingCount = books.where((b) => b.readingStatus == 1).length;
    final finishedCount = books.where((b) => b.readingStatus == 2).length;

    // Tür Analizi (Map kullanarak sayma)
    final Map<String, int> genreCounts = {};
    for (var book in books) {
      final g = book.genre ?? "Diğer";
      genreCounts[g] = (genreCounts[g] ?? 0) + 1;
    }
    // En çok bulunan türleri sırala
    final sortedGenres = genreCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)); // Büyükten küçüğe

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. GENEL ÖZET KARTLARI
          Row(
            children: [
              Expanded(child: _buildInfoCard(Icons.library_books, "$totalBooks", "Kitap", Colors.blueAccent)),
              const SizedBox(width: 16),
              Expanded(child: _buildInfoCard(Icons.layers, "$totalPages", "Sayfa", Colors.greenAccent)),
            ],
          ),
          const SizedBox(height: 30),

          // 2. OKUMA DURUMU GRAFİĞİ (PIE CHART)
          const Text("Okuma Durumu", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                // Grafik
                Expanded(
                  flex: 3,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: [
                        if (finishedCount > 0)
                          PieChartSectionData(value: finishedCount.toDouble(), color: Colors.greenAccent, radius: 50, showTitle: false),
                        if (readingCount > 0)
                          PieChartSectionData(value: readingCount.toDouble(), color: Colors.orangeAccent, radius: 60, showTitle: false), // Okunanı biraz büyük yapalım
                        if (toReadCount > 0)
                          PieChartSectionData(value: toReadCount.toDouble(), color: Colors.grey, radius: 40, showTitle: false),
                      ],
                    ),
                  ),
                ),
                // Açıklamalar (Legend)
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLegend(Colors.greenAccent, "Bitti ($finishedCount)"),
                      const SizedBox(height: 8),
                      _buildLegend(Colors.orangeAccent, "Okunuyor ($readingCount)"),
                      const SizedBox(height: 8),
                      _buildLegend(Colors.grey, "Okunacak ($toReadCount)"),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // 3. TÜR DAĞILIMI (LİSTE)
          const Text("Tür Dağılımı (Top 5)", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...sortedGenres.take(5).map((entry) {
            // Yüzde hesabı
            final percentage = (entry.value / totalBooks * 100).toStringAsFixed(1);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.category, color: Color(0xFFBB86FC), size: 16),
                  const SizedBox(width: 10),
                  Expanded(child: Text(entry.key, style: const TextStyle(color: Colors.white))),
                  Text("${entry.value} Kitap", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFBB86FC).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text("%$percentage", style: const TextStyle(color: Color(0xFFBB86FC), fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }).toList(),

          const SizedBox(height: 50),
        ],
      ),
    );
  }

  // --- YARDIMCI WIDGETLAR ---

  Widget _buildInfoCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}