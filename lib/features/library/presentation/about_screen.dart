import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart'; // Sürüm bilgisi için (Opsiyonel ama şık)
import 'package:url_launcher/url_launcher.dart'; // Mail atmak için

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _version = "1.0.0";

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getVersionInfo();
  }

  // Uygulama sürümünü çeken fonksiyon
  void _getVersionInfo() async {
    // Eğer package_info_plus yoksa burayı elle "1.0.0" yapabilirsiniz.
    // Şimdilik varsayılan olarak bırakıyorum.
    setState(() => _version = "1.0.0 Pro");
  }

  // --- MAIL GÖNDERME FONKSİYONU ---
  void _sendFeedback() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'iletisim@sizindomaininiz.com',
      queryParameters: {
        'subject': 'Bibliotheca Geri Bildirim',
        'body': 'Merhaba, uygulamanızla ilgili şunları söylemek istiyorum:\n\n'
      },
    );

    try {
      // canLaunchUrl kontrolünü atlayıp direkt açmayı deniyoruz
      await launchUrl(emailLaunchUri);
    } catch (e) {
      debugPrint("Mail hatası: $e");
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Mail uygulaması bulunamadı veya açılamadı.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Hakkında ve Yardım"),
        backgroundColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFBB86FC),
          labelColor: const Color(0xFFBB86FC),
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: "Hakkında"),
            Tab(text: "Yardım / SSS"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // --- 1. SEKME: HAKKINDA ---
          _buildAboutTab(),

          // --- 2. SEKME: YARDIM ---
          _buildHelpTab(),
        ],
      ),
    );
  }

  Widget _buildAboutTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white10,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFBB86FC), width: 2),
              ),
              child: const Icon(Icons.auto_stories, size: 60, color: Color(0xFFBB86FC)),
            ),
            const SizedBox(height: 20),

            // İsim ve Sürüm
            const Text(
              "Bibliotheca",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              "Sürüm $_version",
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 30),

            // Açıklama
            const Text(
              "Bibliotheca, kişisel kütüphanenizi dijitalleştirmek, kitaplarınızı takip etmek ve okuma alışkanlığınızı yönetmek için tasarlanmış profesyonel bir araçtır.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            const SizedBox(height: 40),

            // Geri Bildirim Butonu
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFBB86FC),
                  foregroundColor: Colors.black,
                ),
                onPressed: _sendFeedback,
                icon: const Icon(Icons.mail_outline),
                label: const Text("Geri Bildirim Gönder"),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Görüşleriniz bizim için değerli.",
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildFaqItem("Kitap nasıl eklerim?", "Ana ekrandaki 'Kitap Ekle' butonuna basarak barkodu taratabilir veya 'Kalem' ikonuna basarak elle ekleyebilirsiniz."),
        _buildFaqItem("Kitap bilgilerini düzenleyebilir miyim?", "Evet, kitabın detay sayfasına gidip ilgili alanlara tıklayarak (Puan, Durum, Konum vb.) düzenleme yapabilirsiniz."),
        _buildFaqItem("Yedekleme nasıl çalışır?", "Ayarlar menüsünden 'Yedeği Dışa Aktar' diyerek tüm kütüphanenizi bir dosya olarak kaydedebilirsiniz."),
        _buildFaqItem("Alıntı tarama nedir?", "Kitap detayında 'Alıntılar' sekmesine geçip kamerayı kullanarak kitaptan beğendiğiniz kısımları metne dönüştürebilirsiniz."),
        _buildFaqItem("Kitabı ödünç verdiğimde ne olur?", "Kitap 'Dışarıdakiler' listesine taşınır ve kırmızı çerçeve ile işaretlenir. İade aldığınızda tekrar rafa döner."),
      ],
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Card(
      color: const Color(0xFF1E1E1E),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        title: Text(question, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(answer, style: const TextStyle(color: Colors.white70, height: 1.4)),
          ),
        ],
      ),
    );
  }
}