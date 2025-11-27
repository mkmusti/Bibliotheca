import 'dart:io';
import 'package:bibliotheca/core/theme/theme_provider.dart'; // Tema Yöneticisi
import 'package:bibliotheca/features/library/data/library_repository.dart';
import 'package:easy_localization/easy_localization.dart'; // Dil Paketi
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLoading = false;

  // --- YEDEKLEME (EXPORT) ---
  void _backupLibrary() async {
    setState(() => _isLoading = true);
    try {
      // 1. Veriyi Repository'den al
      final jsonString = await ref.read(libraryRepositoryProvider).exportBooksToJson();

      // 2. Geçici dosya oluştur
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/bibliotheca_backup.json');
      await file.writeAsString(jsonString);

      // 3. Paylaş (WhatsApp, Drive, Mail vb.)
      if (mounted) {
        await Share.shareXFiles([XFile(file.path)], text: 'Bibliotheca Kitap Yedegi');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- GERİ YÜKLEME (IMPORT) ---
  void _restoreLibrary() async {
    try {
      // 1. Dosya Seçtir
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        setState(() => _isLoading = true);
        File file = File(result.files.single.path!);
        String jsonString = await file.readAsString();

        // 2. Veritabanına Yaz
        int count = await ref.read(libraryRepositoryProvider).importBooksFromJson(jsonString);

        if (mounted) {
          showDialog(
            context: context,
            builder: (c) => AlertDialog(
              backgroundColor: const Color(0xFF1E1E1E),
              title: const Text("İşlem Başarılı", style: TextStyle(color: Colors.white)),
              content: Text("$count kitap başarıyla kütüphaneye eklendi.", style: const TextStyle(color: Colors.white70)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: const Text("Tamam")),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mevcut tema durumunu kontrol et
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      // Arka plan rengini temaya göre ayarla
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Ayarlar"),
        backgroundColor: Colors.transparent,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC)))
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- BÖLÜM 1: GÖRÜNÜM & DİL ---
          const Text("GÖRÜNÜM & DİL", style: TextStyle(color: Color(0xFFBB86FC), fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 10),

          Card(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // TEMA DEĞİŞTİRME
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.dark_mode, color: isDarkMode ? Colors.white70 : Colors.black54),
                          const SizedBox(width: 12),
                          Text("Karanlık Mod", style: TextStyle(color: isDarkMode ? Colors.white : Colors.black, fontSize: 16)),
                        ],
                      ),
                      Switch(
                        value: isDarkMode,
                        activeColor: const Color(0xFFBB86FC),
                        onChanged: (value) {
                          ref.read(themeProvider.notifier).toggleTheme(value);
                        },
                      ),
                    ],
                  ),
                  Divider(color: isDarkMode ? Colors.white12 : Colors.black12),

                  // DİL DEĞİŞTİRME
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.language, color: isDarkMode ? Colors.white70 : Colors.black54),
                          const SizedBox(width: 12),
                          Text("Dil / Language", style: TextStyle(color: isDarkMode ? Colors.white : Colors.black, fontSize: 16)),
                        ],
                      ),
                      DropdownButton<String>(
                        value: context.locale.languageCode, // Mevcut dil
                        dropdownColor: isDarkMode ? const Color(0xFF2C2C2C) : Colors.white,
                        style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                        underline: Container(),
                        items: const [
                          DropdownMenuItem(value: 'tr', child: Text("🇹🇷 Türkçe")),
                          DropdownMenuItem(value: 'en', child: Text("🇺🇸 English")),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            context.setLocale(Locale(val)); // Dili değiştir
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          // --- BÖLÜM 2: VERİ YÖNETİMİ ---
          const Text("VERİ YÖNETİMİ", style: TextStyle(color: Color(0xFFBB86FC), fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 10),

          // YEDEKLE KARTI
          _buildSettingsCard(
            context,
            icon: Icons.cloud_upload,
            title: "Yedeği Dışa Aktar",
            subtitle: "Kütüphaneni kaybetme. Dosyayı mail at veya Drive'a kaydet.",
            color: Colors.blueAccent,
            onTap: _backupLibrary,
            isDarkMode: isDarkMode,
          ),

          const SizedBox(height: 16),

          // GERİ YÜKLE KARTI
          _buildSettingsCard(
            context,
            icon: Icons.cloud_download,
            title: "Yedeği Geri Yükle",
            subtitle: ".json yedek dosyasını seçerek kitaplarını geri getir.",
            color: Colors.greenAccent,
            onTap: _restoreLibrary,
            isDarkMode: isDarkMode,
          ),

          const SizedBox(height: 30),
          Divider(color: isDarkMode ? Colors.white12 : Colors.black12),
          Center(child: Text("Bibliotheca Pro v1.0", style: TextStyle(color: isDarkMode ? Colors.white24 : Colors.black38))),
        ],
      ),
    );
  }

  // Ayarlar Kartı Tasarımı
  Widget _buildSettingsCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap, required bool isDarkMode}) {
    return Card(
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: isDarkMode ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: isDarkMode ? Colors.white54 : Colors.black54, fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: isDarkMode ? Colors.white24 : Colors.black26, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}