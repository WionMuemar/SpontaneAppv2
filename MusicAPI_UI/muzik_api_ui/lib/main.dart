import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'models.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

void main() {
  HttpOverrides.global = MyHttpOverrides();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spontane',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF1DB954),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1DB954),
          surface: Color(0xFF181818),
        ),
      ),
      home: const AnaEkran(),
    );
  }
}

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  String get baseUrl => kIsWeb ? "https://localhost:7132" : "https://10.0.2.2:7132";
  List<Sanatci> _tumSanatcilar = [];
  List<Sanatci> _filtreliSanatcilar = [];

  Sanatci? _seciliSanatci;
  Album? _seciliAlbum;
  Album? _aktifCalanAlbum;
  String? _aktifCalanSanatciAd;
  bool _yukleniyor = false;

  // --- ÜYELİK VE ROL DURUMLARI ---
  bool _isLoggedIn = false;
  String _currentUserRole = 'User'; // 'User' veya 'Admin'
  String _currentUserEmail = '';
  String _currentUserName = ''; // İsim tutucu
  bool _showFavoritesTab = false; // Favoriler sekmesi durumu
  List<String> _favoriSarkilar = []; // Favoriye eklenen şarkıların isimleri

  final _isimCtrl = TextEditingController(); // Kayıt için

  // --- MÜZİK ÇALAR DURUMU ---
  String? _aktifCalanSarki;
  bool _isPlaying = false;

  // Arama Kontrolleri
  final _sanatciAramaCtrl = TextEditingController();
  final _albumAramaCtrl = TextEditingController();

  // Form Kontrolleri
  final _sanatciIdCtrl = TextEditingController();
  final _sanatciAdCtrl = TextEditingController();
  final _sanatciUlkeCtrl = TextEditingController();
  String _seciliTur = 'Rock';

  // Auth Kontrolleri
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _verileriYukle();
    _sanatciAramaCtrl.addListener(_sanatciFiltrele);
  }

  void _sanatciFiltrele() {
    setState(() {
      _filtreliSanatcilar = _tumSanatcilar
          .where((s) => s.ad.toLowerCase().contains(_sanatciAramaCtrl.text.toLowerCase()))
          .toList();
    });
  }

  Future<void> _verileriYukle() async {
    setState(() => _yukleniyor = true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/v1/Muzik'));
      if (response.statusCode == 200) {
        final veri = MuzikArsivi.fromJson(jsonDecode(response.body));
        setState(() {
          _tumSanatcilar = veri.sanatcilar;
          _filtreliSanatcilar = veri.sanatcilar;
          _seciliSanatci = null;
          _seciliAlbum = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bağlantı Hatası: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _yukleniyor = false);
    }
  }

  Future<void> _sanatciEkle() async {
    if (_sanatciIdCtrl.text.isEmpty || _sanatciAdCtrl.text.isEmpty) return;
    final yeniSanatci = Sanatci(
      id: _sanatciIdCtrl.text,
      ad: _sanatciAdCtrl.text,
      ulke: _sanatciUlkeCtrl.text,
      tur: _seciliTur,
      albumler: [],
    );

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/Muzik'),
        headers: {
          "Content-Type": "application/json",
          "X-User-Role": _currentUserRole // BACKEND BURADAN ADMİN Mİ DİYE BAKACAK
        },
        body: jsonEncode(yeniSanatci.toJson()),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        _sanatciIdCtrl.clear();
        _sanatciAdCtrl.clear();
        _sanatciUlkeCtrl.clear();
        _verileriYukle();
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _sanatciSil(String id) async {
    try {
      final response = await http.delete(
          Uri.parse('$baseUrl/api/v1/Muzik/$id'),
          headers: {"X-User-Role": _currentUserRole});
      if (response.statusCode == 200) {
        _verileriYukle();
      }
    } catch (e) {
      print(e);
    }
  }

  // --- AUTH DİALOGLARI ---
  void _showLoginDialog() {
    _emailCtrl.clear();
    _passwordCtrl.clear();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Oturum Aç", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildInputKutusu(_emailCtrl, "E-Posta Adresi"),
            const SizedBox(height: 10),
            TextField(
              controller: _passwordCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: "Şifre",
                filled: true,
                fillColor: const Color(0xFF242424),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Hesabın yok mu?", style: TextStyle(color: Colors.grey, fontSize: 12)),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showRegisterDialog();
              },
              child: const Text("Kaydol", style: TextStyle(color: Color(0xFF1DB954))),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1DB954), foregroundColor: Colors.black),
            onPressed: () async {
              if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('E-posta ve şifre alanları boş bırakılamaz!'), backgroundColor: Colors.orange),
                );
                return;
              }

              try {
                final response = await http.post(
                  Uri.parse('$baseUrl/api/v1/Auth/login'),
                  headers: {"Content-Type": "application/json"},
                  body: jsonEncode({
                    "Email": _emailCtrl.text.trim(),
                    "Sifre": _passwordCtrl.text.trim()
                  }),
                );

                if (response.statusCode == 200) {
                  final veri = jsonDecode(response.body);
                  setState(() {
                    _isLoggedIn = true;
                    _currentUserEmail = veri['email'] ?? veri['Email'];
                    _currentUserRole = veri['rol'] ?? veri['Rol'];
                    _currentUserName = veri['ad'] ?? veri['Ad'] ?? '';

                    // API'den gelen favorileri listeye dönüştürme
                    var favoriler = veri['favoriler'] ?? veri['Favoriler'];
                    if (favoriler != null) {
                      _favoriSarkilar = List<String>.from(favoriler);
                    } else {
                      _favoriSarkilar = [];
                    }
                    _showFavoritesTab = false; // Giriş yapınca ana ekranda başlasın
                  });
                  Navigator.pop(context);
                } else {
                  final hataVerisi = jsonDecode(response.body);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(hataVerisi['mesaj'] ?? 'Giriş başarısız.'), backgroundColor: Colors.red),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Bağlantı hatası oluştu: $e'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("Giriş Yap"),
          ),
        ],
      ),
    );
  }

  void _showRegisterDialog() {
    _emailCtrl.clear(); _passwordCtrl.clear(); _isimCtrl.clear();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        title: const Text("Kayıt Ol", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildInputKutusu(_isimCtrl, "Adınız (Adminler boş bırakabilir)"),
            const SizedBox(height: 10),
            _buildInputKutusu(_emailCtrl, "E-Posta Adresi"),
            const SizedBox(height: 10),
            TextField(
              controller: _passwordCtrl, obscureText: true,
              decoration: InputDecoration(labelText: "Şifre", filled: true, fillColor: const Color(0xFF242424)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1DB954), foregroundColor: Colors.black),
            onPressed: () async {
              if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lütfen e-posta ve şifreyi boş bırakmayın!'), backgroundColor: Colors.orange),
                );
                return;
              }

              try {
                final response = await http.post(
                  Uri.parse('$baseUrl/api/v1/Auth/register'),
                  headers: {"Content-Type": "application/json"},
                  body: jsonEncode({
                    "Ad": _isimCtrl.text.trim(),
                    "Email": _emailCtrl.text.trim(),
                    "Sifre": _passwordCtrl.text.trim()
                  }),
                );

                if (response.statusCode == 200) {
                  Navigator.pop(context);
                  _showLoginDialog();
                } else {
                  final hataVerisi = jsonDecode(response.body);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(hataVerisi['mesaj'] ?? 'Kayıt başarısız.'), backgroundColor: Colors.red),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Bağlantı Hatası: $e'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("Hesabı Oluştur"),
          ),
        ],
      ),
    );
  }

  void _sarkiTiklandi(String sarkiAdi) {
    setState(() {
      _aktifCalanSarki = sarkiAdi;
      _aktifCalanAlbum = _seciliAlbum; // 🌟 O an açık olan albümü çalma listesine kilitler
      _aktifCalanSanatciAd = _seciliSanatci?.ad; // 🌟 O an açık olan sanatçıyı kilitler
      _isPlaying = true;
    });
  }

  Future<void> _favoriButonBasildi(String sarkiAdi) async {
    if (!_isLoggedIn) {
      _showLoginDialog();
      return;
    }
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/Auth/favori'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"Email": _currentUserEmail, "SarkiAd": sarkiAdi}),
      );
      if (response.statusCode == 200) {
        setState(() {
          _favoriSarkilar = List<String>.from(jsonDecode(response.body));
        });
      }
    } catch (e) {
      print("Favori hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF040404),
        title: Row(
          children: [
            const Icon(Icons.library_music, color: Color(0xFF1DB954), size: 28),
            const SizedBox(width: 10),
            const Text('Spontane', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5, color: Colors.white)),
          ],
        ),
        actions: [
          IconButton(
              onPressed: _verileriYukle,
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF1DB954), size: 26)
          ),
          const SizedBox(width: 10),

          // --- SAĞ ÜST DİNAMİK AUTH BUTONLARI ---
          if (!_isLoggedIn) ...[
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: _showLoginDialog,
              child: const Text("Oturum Aç", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            TextButton(
              onPressed: _showRegisterDialog,
              child: const Text("Kaydol", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ] else ...[
            // FAVORİLERİM BUTONU
            IconButton(
              icon: Icon(
                  _showFavoritesTab ? Icons.library_music : Icons.favorite,
                  color: _showFavoritesTab ? Colors.white : const Color(0xFF1DB954)
              ),
              tooltip: "Favorilerim",
              onPressed: () => setState(() => _showFavoritesTab = !_showFavoritesTab),
            ),
            const SizedBox(width: 10),

            // DİNAMİK İSİM / ADMİN YAZISI
            Center(
              child: Text(
                _currentUserRole == 'Admin'
                    ? "$_currentUserEmail (Admin)"
                    : "Merhaba, $_currentUserName!",
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),

            IconButton(
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              onPressed: () => setState(() {
                _isLoggedIn = false;
                _currentUserRole = 'User';
                _favoriSarkilar.clear();
                _aktifCalanSarki = null;
                _showFavoritesTab = false;
              }),
            ),
          ],
          const SizedBox(width: 15),
        ],
      ),
      body: Column(
        children: [
          // 📡 YENİ EKLENEN KANATLI HABER BANDI (Her zaman üstte parlar)
          GununOnerisiBar(baseUrl: baseUrl),

          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF1DB954)))
                : _showFavoritesTab
                ? _buildFavorilerSekmesi() // Sekme açıksa Favorileri Göster
                : Row(                     // Aksi takdirde 3 sütunlu yapıyı göster
              children: [
                // 1. SÜTUN: SANATÇILAR VE EKLEME FORMU (Sadece Admin Görür)
                Expanded(
                  flex: 4,
                  child: Container(
                    color: const Color(0xFF121212),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAramaKutusu(_sanatciAramaCtrl, "Sanatçılarda ara..."),
                        const SizedBox(height: 12),
                        const Text(" Sanatçılar", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 6),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _filtreliSanatcilar.length,
                            itemBuilder: (context, index) {
                              final s = _filtreliSanatcilar[index];
                              bool isSelected = _seciliSanatci?.id == s.id;
                              return Card(
                                color: isSelected ? const Color(0xFF282828) : const Color(0xFF181818),
                                elevation: 0,
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF282828),
                                    child: (s.resimUrl != null && s.resimUrl.trim().isNotEmpty)
                                        ? ClipOval(
                                      child: Image.network(
                                        s.resimUrl,
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          // 🚨 BURASI KRİTİK: Resmi neden yükleyemediğini konsola yazdırıyoruz:
                                          print("Resim Yükleme Hatası (${s.ad}): $error");
                                          return const Icon(Icons.person, color: Colors.grey);
                                        },
                                      ),
                                    )
                                        : const Icon(Icons.person, color: Colors.grey),
                                  ),
                                  title: Text(
                                      s.ad,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF1DB954) : Colors.white)
                                  ),
                                  subtitle: Text("${s.tur} • ${s.ulke}", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  trailing: (_isLoggedIn && _currentUserRole == 'Admin')
                                      ? IconButton(
                                    icon: const Icon(Icons.close, color: Colors.redAccent, size: 20),
                                    onPressed: () => _sanatciSil(s.id),
                                  )
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      _seciliSanatci = s;
                                      _seciliAlbum = null;
                                      _albumAramaCtrl.clear();
                                    });
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_isLoggedIn && _currentUserRole == 'Admin') _buildSanatciEklemeFormu(),
                      ],
                    ),
                  ),
                ),

                // 2. SÜTUN: ALBÜMLER
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFF121212),
                      border: Border(
                        left: BorderSide(color: Colors.white10, width: 0.5),
                        right: BorderSide(color: Colors.white10, width: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAramaKutusu(_albumAramaCtrl, "Albümlerde ara..."),
                        const SizedBox(height: 12),
                        const Text(" Albümler", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 6),
                        Expanded(
                          child: _seciliSanatci == null
                              ? const Center(child: Text("Önce bir sanatçı seçin", style: TextStyle(color: Colors.grey)))
                              : ListView.builder(
                            itemCount: _seciliSanatci!.albumler
                                .where((a) => a.baslik.toLowerCase().contains(_albumAramaCtrl.text.toLowerCase()))
                                .length,
                            itemBuilder: (context, index) {
                              final albumListesi = _seciliSanatci!.albumler
                                  .where((a) => a.baslik.toLowerCase().contains(_albumAramaCtrl.text.toLowerCase()))
                                  .toList();
                              final a = albumListesi[index];
                              bool isSelected = _seciliAlbum?.id == a.id;
                              return Card(
                                color: isSelected ? const Color(0xFF282828) : const Color(0xFF181818),
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                child: ListTile(
                                  title: Text(a.baslik, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(a.yil.toString(), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    // 🛡️ GÜVENLİ KONTROL: Resim URL'si null değilse VE boş değilse Image.network çalışsın
                                    child: (a.resimUrl != null && a.resimUrl.trim().isNotEmpty)
                                        ? Image.network(
                                      a.resimUrl,
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        width: 40,
                                        height: 40,
                                        color: const Color(0xFF282828),
                                        child: const Icon(Icons.album, color: Colors.grey),
                                      ),
                                    )
                                    // Link boşsa doğrudan bu yedek gri ikonu göster, Image.network'ü hiç tetikleme:
                                        : Container(
                                      width: 40,
                                      height: 40,
                                      color: const Color(0xFF282828),
                                      child: const Icon(Icons.album, color: Colors.grey),
                                    ),
                                  ),
                                  onTap: () => setState(() => _seciliAlbum = a),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. SÜTUN: ŞARKILAR
                Expanded(
                  flex: 3,
                  child: Container(
                    color: const Color(0xFF121212),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(" 🎵 Şarkı Listesi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                        const Divider(color: Colors.white10),
                        Expanded(
                          child: _seciliAlbum == null
                              ? const Center(child: Text("İçeriği görmek için albüm seçin", style: TextStyle(color: Colors.grey)))
                              : ListView.builder(
                            itemCount: _seciliAlbum!.sarkilar.length,
                            itemBuilder: (context, index) {
                              final sarki = _seciliAlbum!.sarkilar[index];
                              return ListTile(
                                leading: Text("${index + 1}", style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold)),
                                title: Text(sarki, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
                                trailing: const Icon(Icons.music_note, color: Colors.grey, size: 18),
                                onTap: () => _sarkiTiklandi(sarki),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // --- ALT MÜZİK ÇALAR KONTROL BARI ---
          if (_aktifCalanSarki != null) _buildMuzikCalarBari(),
        ],
      ),
    );
  }

  // FAVORİLER SEKME EKRANI
  Widget _buildFavorilerSekmesi() {
    if (_favoriSarkilar.isEmpty) {
      return const Center(child: Text("Henüz favori şarkınız yok.", style: TextStyle(color: Colors.grey, fontSize: 18)));
    }
    return Container(
      color: const Color(0xFF121212),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("🎵 Favori Şarkılarım", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const Divider(color: Colors.white10, height: 30),
          Expanded(
            child: ListView.builder(
              itemCount: _favoriSarkilar.length,
              itemBuilder: (context, index) {
                return ListTile(
                  leading: const Icon(Icons.favorite, color: Color(0xFF1DB954)),
                  title: Text(_favoriSarkilar[index], style: const TextStyle(color: Colors.white, fontSize: 16)),
                  trailing: const Icon(Icons.play_circle_fill, color: Colors.white54),
                  onTap: () => _sarkiTiklandi(_favoriSarkilar[index]),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMuzikCalarBari() {
    bool isFav = _favoriSarkilar.contains(_aktifCalanSarki!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF181818),
        border: Border(top: BorderSide(color: Colors.white10, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 🖼️ SABİT KALAN GÜVENLİ ALBÜM KAPAĞI
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: (_aktifCalanAlbum?.resimUrl != null && _aktifCalanAlbum!.resimUrl.trim().isNotEmpty)
                ? Image.network(
              _aktifCalanAlbum!.resimUrl, // 🌟 Arayüz gezinmesinden etkilenmeyen sabit çalma görseli
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 48,
                height: 48,
                color: const Color(0xFF282828),
                child: const Icon(Icons.music_note, color: Colors.grey, size: 20),
              ),
            )
                : Container(
              width: 48,
              height: 48,
              color: const Color(0xFF282828),
              child: const Icon(Icons.music_note, color: Colors.grey, size: 20),
            ),
          ),
          const SizedBox(width: 12), // Resim ile şarkı ismi arasındaki boşluk

          // Şarkı ve Sanatçı İsimleri
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _aktifCalanSarki!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                ),
                Text(
                  _aktifCalanSanatciAd ?? "Favorilerden / Bilinmeyen", // 🌟 Gezinmeden etkilenmeyen sabit sanatçı adı
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),

          // Oynat / Durdur Butonu
          Row(
            children: [
              IconButton(
                icon: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 32,
                ),
                onPressed: () => setState(() => _isPlaying = !_isPlaying),
              ),
            ],
          ),

          // Favori ve Kapatma Butonları
          Row(
            children: [
              IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? const Color(0xFF1DB954) : Colors.white,
                ),
                onPressed: () => _favoriButonBasildi(_aktifCalanSarki!),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: () => setState(() {
                  _aktifCalanSarki = null;
                  _aktifCalanAlbum = null; // 🌟 Kapatıldığında hafızayı temizle
                  _aktifCalanSanatciAd = null; // 🌟 Kapatıldığında hafızayı temizle
                  _isPlaying = false;
                }),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildAramaKutusu(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      onChanged: (value) => setState(() {}),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
        filled: true,
        fillColor: const Color(0xFF242424),
        isDense: true,
        contentPadding: const EdgeInsets.all(10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildSanatciEklemeFormu() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF181818),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text("Yeni Sanatçı Ekle (Admin Paneli)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildInputKutusu(_sanatciIdCtrl, "ID")),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: _buildInputKutusu(_sanatciAdCtrl, "Sanatçı Adı")),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildInputKutusu(_sanatciUlkeCtrl, "Ülke")),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: const Color(0xFF242424), borderRadius: BorderRadius.circular(6)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _seciliTur,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF181818),
                      items: <String>['Rock', 'Pop', 'Caz', 'Metal', 'Klasik', 'Tavsiye'].map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value, style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) => setState(() => _seciliTur = val!),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1DB954),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _sanatciEkle,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Kütüphaneye Ekle', style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildInputKutusu(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 12),
        filled: true,
        fillColor: const Color(0xFF242424),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
      ),
    );
  }
}

// ============================================================================
// 🚀 DİNAMİK MARQUEE (SAĞDAN SOLA KAYAN SÖZ) BARI WIDGET'I
// ============================================================================
class GununOnerisiBar extends StatefulWidget {
  final String baseUrl;
  const GununOnerisiBar({super.key, required this.baseUrl});

  @override
  State<GununOnerisiBar> createState() => _GununOnerisiBarState();
}

class _GununOnerisiBarState extends State<GununOnerisiBar> with SingleTickerProviderStateMixin {
  String _onerilenSoz = "Günün önerisi yükleniyor...";
  late AnimationController _animationController;
  bool _isFetching = false;

  @override
  void initState() {
    super.initState();

    // Animasyon hızı (16 saniyede bir tur tamamlanır, değiştirebilirsin)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 35),
    );

    // Animasyon durum dinleyicisi: Metin sol taraftan tamamen çıkınca tetiklenir
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _yeniSozGetirVeBaslat();
      }
    });

    // İlk açılışta veriyi getir ve kaydırmayı başlat
    _yeniSozGetirVeBaslat();
  }

  Future<void> _yeniSozGetirVeBaslat() async {
    if (_isFetching) return;
    _isFetching = true;

    // Yeni istek atılırken animasyonu durdurup sıfırlıyoruz
    _animationController.stop();
    _animationController.value = 0.0;

    String varsayilanHataSozu = "Müzik ruhun gıdasıdır... Yeni bir melodi keşfetmek için harika bir gün!";
    String cekilenSoz = varsayilanHataSozu;

    try {
      final response = await http.get(Uri.parse('${widget.baseUrl}/api/v1/Muzik/gunun-onerisi'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Backend'in json şemasına tam uyumlu parse işlemi
        if (data['sanatcilar'] != null &&
            data['sanatcilar'].isNotEmpty &&
            data['sanatcilar'][0]['albumler'] != null &&
            data['sanatcilar'][0]['albumler'].isNotEmpty) {

          cekilenSoz = data['sanatcilar'][0]['albumler'][0]['baslik'] ?? varsayilanHataSozu;
        }
      }
    } catch (e) {
      print("API Öneri Hatası: $e");
    }

    if (mounted) {
      setState(() {
        _onerilenSoz = "🎵 Günün İlhamı: $cekilenSoz ✨";
        _isFetching = false;
      });
      // Veri yerleşti, animasyonu baştan sona doğru yürüt
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 38,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E3C72), Color(0xFF2A5298)], // Şık Spotify-ish mavi gradyan
        ),
        boxShadow: [
          BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRect( // Yazının taşan kısımlarının görünmesini engeller
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FractionalTranslation(
              // Animasyon 0.0 iken Offset X = 1.0 (Tam ekranın sağ dışı)
              // Animasyon 1.0 iken Offset X = -1.5 (Ekranın sol dışına kayıp gider)
              translation: Offset(1.0 - (_animationController.value * 2.5), 0.0),
              child: child,
            );
          },
          child: Center(
            child: Text(
              _onerilenSoz,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
              ),
              maxLines: 1,
              softWrap: false, // Alt satıra geçmeyi engeller, tek hat akar
            ),
          ),
        ),
      ),
    );
  }
}