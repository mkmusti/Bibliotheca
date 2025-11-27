import 'dart:io';
import 'package:bibliotheca/features/library/data/book.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class QuoteScannerScreen extends StatefulWidget {
  const QuoteScannerScreen({super.key});

  @override
  State<QuoteScannerScreen> createState() => _QuoteScannerScreenState();
}

class _QuoteScannerScreenState extends State<QuoteScannerScreen> {
  final _picker = ImagePicker();
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  bool _isProcessing = false;
  String? _extractedText;

  // Kamerayı Başlat
  Future<void> _scanPage() async {
    setState(() => _isProcessing = true);
    try {
      final photo = await _picker.pickImage(source: ImageSource.camera);

      if (photo != null) {
        final inputImage = InputImage.fromFilePath(photo.path);
        final recognizedText = await _textRecognizer.processImage(inputImage);

        setState(() {
          // Satır sonlarını birleştirerek daha düzgün bir paragraf yapalım
          _extractedText = recognizedText.text.replaceAll('\n', ' ');
        });
      }
    } catch (e) {
      debugPrint("Hata: $e");
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Ekran açılır açılmaz kamerayı tetikle
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanPage());
  }

  @override
  void dispose() {
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Alıntı Tara"),
        backgroundColor: Colors.transparent,
      ),
      body: _isProcessing
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFBB86FC)))
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const Text(
                    "Taranan Metin:",
                    style: TextStyle(
                        color: Colors.white54, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  // Metin Düzenleme Alanı
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: TextField(
                        controller: TextEditingController(text: _extractedText),
                        onChanged: (val) =>
                            _extractedText = val, // Düzenlemeyi kaydet
                        maxLines: null, // Sınırsız satır
                        style:
                            const TextStyle(color: Colors.white, height: 1.5),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText:
                              "Fotoğraf çekilmedi veya metin bulunamadı. Tekrar deneyin.",
                          hintStyle: TextStyle(color: Colors.white24),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      // Tekrar Çek Butonu
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _scanPage,
                          icon:
                              const Icon(Icons.camera_alt, color: Colors.white),
                          label: const Text("Tekrar Çek",
                              style: TextStyle(color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Kaydet Butonu
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFBB86FC),
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            if (_extractedText != null &&
                                _extractedText!.isNotEmpty) {
                              // Metni geri gönder
                              Navigator.pop(context, _extractedText);
                            }
                          },
                          icon: const Icon(Icons.check),
                          label: const Text("Bu Kısmı Al"),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
    );
  }
}
