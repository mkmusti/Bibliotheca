import 'dart:io';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class AddBookManualScreen extends ConsumerStatefulWidget {
  final Book? bookToEdit;
  const AddBookManualScreen({super.key, this.bookToEdit});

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

  XFile? _capturedImage;
  bool _isProcessing = false;

  // Puan durumu
  double _currentRating = 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.bookToEdit != null) {
      _titleController.text = widget.bookToEdit!.title;
      _authorController.text = widget.bookToEdit!.author;
      _pageController.text = widget.bookToEdit!.pageCount?.toString() ?? "";
      _descController.text = widget.bookToEdit!.description ?? "";
      _currentRating = widget.bookToEdit!.rating;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _pageController.dispose();
    _descController.dispose();
    _textRecognizer.close();
    super.dispose();
  }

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

  Future<void> _runOCR(TextEditingController controller) async {
    if (_capturedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("OCR için lütfen önce YENİ bir fotoğraf çekin.")),
      );
      return;
    }
    setState(() => _isProcessing = true);
    try {
      final inputImage = InputImage.fromFilePath(_capturedImage!.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (mounted) {
        _showTextSelectionDialog(recognizedText.blocks, controller);
      }
    } catch (e) {
      debugPrint("OCR Hatası: $e");
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showTextSelectionDialog(
      List<TextBlock> blocks, TextEditingController controller) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (context) {
        if (blocks.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Text("Yazı bulunamadı.", style: TextStyle(color: Colors.white)),
          );
        }
        return Column(
          children: [
            Container(
                width: 40, height: 4, color: Colors.grey[700],
                margin: const EdgeInsets.symmetric(vertical: 10)),
            const Text("Seçmek için metne dokunun",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView.separated(
                itemCount: blocks.length,
                separatorBuilder: (c, i) => const Divider(color: Colors.white12, height: 1),
                itemBuilder: (context, index) {
                  final text = blocks[index].text.replaceAll("\n", " ");
                  return ListTile(
                    title: Text(text, style: const TextStyle(color: Colors.white70)),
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

  void _saveBook() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kitap adı gerekli.")));
      return;
    }

    // Nesneyi hazırla
    final bookToSave = widget.bookToEdit ?? Book();

    bookToSave
      ..title = _titleController.text
      ..author = _authorController.text.isEmpty ? "Bilinmeyen Yazar" : _authorController.text
      ..pageCount = int.tryParse(_pageController.text) ?? 0
      ..description = _descController.text
      ..rating = _currentRating;

    if (_capturedImage != null) {
      bookToSave.coverUrl = _capturedImage!.path;
    }

    // YENİ EKLENİYORSA TARİH ATA
    if (widget.bookToEdit == null) {
      bookToSave.addedDate = DateTime.now();
      // YENİ KAYIT FONKSİYONU
      await ref.read(libraryRepositoryProvider).addBook(bookToSave);
    } else {
      // GÜNCELLEME FONKSİYONU (ID DEĞİŞTİRMEZ)
      await ref.read(libraryRepositoryProvider).updateBook(bookToSave);
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("'${_titleController.text}' ${widget.bookToEdit == null ? 'eklendi' : 'güncellendi'}!"),
          backgroundColor: const Color(0xFFBB86FC),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  ImageProvider? _getImageProvider() {
    if (_capturedImage != null) {
      return FileImage(File(_capturedImage!.path));
    } else if (widget.bookToEdit?.coverUrl != null && widget.bookToEdit!.coverUrl!.isNotEmpty) {
      if (widget.bookToEdit!.coverUrl!.startsWith('http')) {
        return NetworkImage(widget.bookToEdit!.coverUrl!);
      } else {
        return FileImage(File(widget.bookToEdit!.coverUrl!));
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.bookToEdit != null;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(isEditMode ? "Kitabı Düzenle" : "Manuel Kitap Ekle"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _takeCoverPhoto,
                  child: Container(
                    height: 200, width: double.infinity,
                    decoration: BoxDecoration(
                        color: Colors.white10, borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                        image: _getImageProvider() != null
                            ? DecorationImage(image: _getImageProvider()!, fit: BoxFit.cover)
                            : null),
                    child: (_capturedImage == null && (widget.bookToEdit?.coverUrl == null))
                        ? const Icon(Icons.add_a_photo, size: 40, color: Color(0xFFBB86FC))
                        : null,
                  ),
                ),
                const SizedBox(height: 20),
                // PUANLAMA
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      onPressed: () => setState(() => _currentRating = index + 1.0),
                      icon: Icon(
                        index < _currentRating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                _buildOCRField("Kitap Adı", _titleController, icon: Icons.title),
                const SizedBox(height: 20),
                _buildOCRField("Yazar", _authorController, icon: Icons.person),
                const SizedBox(height: 20),
                _buildBasicField("Sayfa Sayısı", _pageController, isNumber: true),
                const SizedBox(height: 20),
                _buildBasicField("Özet / Açıklama", _descController, maxLines: 4),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFBB86FC), foregroundColor: Colors.black),
                    onPressed: _saveBook,
                    child: Text(isEditMode ? "Değişiklikleri Kaydet" : "Kütüphaneye Kaydet", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
          if (_isProcessing) Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC)))),
        ],
      ),
    );
  }

  Widget _buildOCRField(String label, TextEditingController controller, {required IconData icon}) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label, labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: Colors.white54),
        filled: true, fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        suffixIcon: IconButton(
          icon: const Icon(Icons.document_scanner_outlined, color: Color(0xFFBB86FC)),
          onPressed: () => _runOCR(controller),
        ),
      ),
    );
  }

  Widget _buildBasicField(String label, TextEditingController controller, {bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label, labelStyle: const TextStyle(color: Colors.white70),
        filled: true, fillColor: Colors.white10,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}