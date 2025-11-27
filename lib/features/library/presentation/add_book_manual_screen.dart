import 'dart:io'; // Dosya işlemleri için gerekli
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class AddBookManualScreen extends ConsumerStatefulWidget {
  const AddBookManualScreen({super.key});

  @override
  ConsumerState<AddBookManualScreen> createState() =>
      _AddBookManualScreenState();
}

class _AddBookManualScreenState extends ConsumerState<AddBookManualScreen> {
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _pageController = TextEditingController();
  final _descController = TextEditingController();

  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _picker = ImagePicker();

  // Çekilen ana fotoğrafı burada tutacağız
  XFile? _capturedImage;
  bool _isProcessing = false;

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _pageController.dispose();
    _descController.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  // --- 1. ANA KAPAK FOTOĞRAFINI ÇEKME ---
  Future<void> _takeCoverPhoto() async {
    try {
      final photo =
          await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo != null) {
        setState(() {
          _capturedImage = photo;
        });
      }
    } catch (e) {
      debugPrint("Kamera Hatası: $e");
    }
  }

  // --- 2. ÇEKİLMİŞ FOTOĞRAFTAN YAZI OKUMA (OCR) ---
  Future<void> _runOCR(TextEditingController controller) async {
    // Önce fotoğraf çekilmiş mi kontrol et
    if (_capturedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Önce yukarıdan bir kapak fotoğrafı çekmelisiniz.")),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // Hafızadaki fotoğrafı kullan
      final inputImage = InputImage.fromFilePath(_capturedImage!.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (mounted) {
        _showTextSelectionDialog(recognizedText.blocks, controller);
      }
    } catch (e) {
      debugPrint("OCR Hatası: $e");
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Metin okunamadı.")));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // (Bu kısım aynı) Bulunan metinleri listeleme penceresi
  void _showTextSelectionDialog(
      List<TextBlock> blocks, TextEditingController controller) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (context) {
        if (blocks.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Text("Fotoğrafta anlamlı bir yazı bulunamadı.",
                style: TextStyle(color: Colors.white)),
          );
        }
        return Column(
          children: [
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    color: Colors.grey[700],
                    margin: const EdgeInsets.symmetric(vertical: 10))),
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text("Aktarmak istediğiniz yazıyı seçin",
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: blocks.length,
                separatorBuilder: (c, i) =>
                    const Divider(color: Colors.white12, height: 1),
                itemBuilder: (context, index) {
                  final text = blocks[index]
                      .text
                      .replaceAll("\n", " "); // Alt satırları birleştir
                  if (text.trim().isEmpty) return const SizedBox.shrink();
                  return ListTile(
                    title: Text(text,
                        style: const TextStyle(color: Colors.white70)),
                    onTap: () {
                      controller.text = text;
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // --- 3. KAYDETME (Kapak Resmiyle Birlikte) ---
  void _saveBook() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Kitap adı girmelisiniz.")));
      return;
    }

    final newBook = Book()
      ..title = _titleController.text
      ..author = _authorController.text.isEmpty
          ? "Bilinmeyen Yazar"
          : _authorController.text
      ..pageCount = int.tryParse(_pageController.text) ?? 0
      ..description = _descController.text
      // !!! KRİTİK NOKTA: Çekilen yerel fotoğrafın yolunu kaydediyoruz !!!
      ..coverUrl = _capturedImage?.path
      ..addedDate = DateTime.now();

    await ref.read(libraryRepositoryProvider).addBook(newBook);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("'${_titleController.text}' kütüphaneye eklendi!"),
          backgroundColor: const Color(0xFFBB86FC),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Manuel Kitap Ekle"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // --- FOTOĞRAF ALANI ---
                GestureDetector(
                  onTap: _takeCoverPhoto,
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                        // Eğer fotoğraf çekildiyse onu göster, yoksa ikon göster
                        image: _capturedImage != null
                            ? DecorationImage(
                                image: FileImage(File(_capturedImage!
                                    .path)), // Yerel dosradan oku
                                fit: BoxFit.cover)
                            : null),
                    child: _capturedImage == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo,
                                  size: 40, color: Color(0xFFBB86FC)),
                              SizedBox(height: 10),
                              Text(
                                  "Kapak Fotoğrafı Çek\n(OCR için kullanılacak)",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.white54)),
                            ],
                          )
                        : null,
                  ),
                ),

                const SizedBox(height: 30),

                _buildOCRField("Kitap Adı", _titleController,
                    icon: Icons.title),
                const SizedBox(height: 20),
                _buildOCRField("Yazar", _authorController, icon: Icons.person),
                const SizedBox(height: 20),
                _buildBasicField("Sayfa Sayısı", _pageController,
                    isNumber: true),
                const SizedBox(height: 20),
                _buildBasicField("Özet / Açıklama", _descController,
                    maxLines: 4),

                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFBB86FC),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: _saveBook,
                    child: const Text("Kütüphaneye Kaydet",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),

          // Yükleniyor göstergesi (OCR yapılırken)
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFFBB86FC))),
            )
        ],
      ),
    );
  }

  Widget _buildOCRField(String label, TextEditingController controller,
      {required IconData icon}) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: Colors.white54),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        // SİHİRLİ BUTON (Artık kamera açmıyor, var olanı tarıyor)
        suffixIcon: IconButton(
          icon: const Icon(Icons.document_scanner_outlined,
              color: Color(0xFFBB86FC)),
          tooltip: "Fotoğraftan Oku",
          onPressed: () => _runOCR(controller),
        ),
      ),
    );
  }

  Widget _buildBasicField(String label, TextEditingController controller,
      {bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
      ),
    );
  }
}
