import 'dart:io';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:bibliotheca/features/library/presentation/book_detail_screen.dart'; // Detaya gitmek için
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// Sadece ödünç verilenleri dinleyen Provider
final lentBooksStreamProvider = StreamProvider<List<Book>>((ref) async* {
  final repository = ref.read(libraryRepositoryProvider);
  yield* repository.watchLentBooks();
});

class LentBooksScreen extends ConsumerWidget {
  const LentBooksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lentBooksAsync = ref.watch(lentBooksStreamProvider);
    final dateFormat = DateFormat('dd MMM yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Ödünç Verilenler",
            style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: lentBooksAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFFBB86FC))),
        error: (err, stack) => Center(
            child:
                Text('Hata: $err', style: const TextStyle(color: Colors.red))),
        data: (books) {
          if (books.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_user,
                      size: 80, color: Colors.green.withOpacity(0.2)),
                  const SizedBox(height: 16),
                  const Text("Tüm kitapların güvende!",
                      style: TextStyle(color: Colors.white54, fontSize: 18)),
                  const Text("Şu an kimseye borç vermemişsin.",
                      style: TextStyle(color: Colors.white24)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              return Card(
                color: const Color(0xFF1E1E1E),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                        color: Colors.redAccent
                            .withOpacity(0.3)) // Hafif kırmızı çerçeve
                    ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  onTap: () {
                    // Detay sayfasına git (Oradan iade alabilir)
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                BookDetailScreen(book: book)));
                  },
                  // KAPAK RESMİ (Sol taraf)
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 50,
                      height: 80,
                      child: book.coverUrl != null
                          ? (book.coverUrl!.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: book.coverUrl!, fit: BoxFit.cover)
                              : Image.file(File(book.coverUrl!),
                                  fit: BoxFit.cover))
                          : Container(
                              color: Colors.grey[800],
                              child: const Icon(Icons.book)),
                    ),
                  ),
                  // BİLGİLER
                  title: Text(book.title,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person,
                                size: 16, color: Color(0xFFBB86FC)),
                            const SizedBox(width: 5),
                            Text(book.borrowerName ?? "Bilinmiyor",
                                style:
                                    const TextStyle(color: Color(0xFFBB86FC))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 5),
                            Text(
                                book.lentDate != null
                                    ? dateFormat.format(book.lentDate!)
                                    : "-",
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // İADE AL BUTONU (Hızlı işlem)
                  trailing: IconButton(
                    icon: const Icon(Icons.undo, color: Colors.greenAccent),
                    tooltip: "İade Alındı Olarak İşaretle",
                    onPressed: () async {
                      // Hızlı İade Alma
                      book.isLent = false;
                      book.borrowerName = null;
                      book.lentDate = null;
                      await ref
                          .read(libraryRepositoryProvider)
                          .updateBook(book);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text("${book.title} iade alındı.")));
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
