class MuzikArsivi {
  final List<Sanatci> sanatcilar;

  MuzikArsivi({required this.sanatcilar});

  factory MuzikArsivi.fromJson(Map<String, dynamic> json) {
    var list = json['sanatcilar'] as List? ?? [];
    List<Sanatci> sanatciListesi = list.map((i) => Sanatci.fromJson(i)).toList();
    return MuzikArsivi(sanatcilar: sanatciListesi);
  }
}

class Sanatci {
  final String id;
  final String ad;
  final String ulke;
  final String tur;
  final String resimUrl; // 1. Alan tanımı
  final List<Album> albumler;

  Sanatci({
    required this.id,
    required this.ad,
    required this.ulke,
    required this.tur,
    this.resimUrl = '', // 2. Varsayılan değer (Böylece ekleme fonksiyonun patlamaz)
    required this.albumler,
  });

  factory Sanatci.fromJson(Map<String, dynamic> json) {
    var list = json['albumler'] as List? ?? [];
    List<Album> albumListesi = list.map((i) => Album.fromJson(i)).toList();
    return Sanatci(
      id: json['id'] ?? '',
      ad: json['ad'] ?? '',
      ulke: json['ulke'] ?? '',
      tur: json['tur'] ?? '',
      // 🌟 Tüm harf kombinasyonlarını tarıyoruz ki null kalmasın:
      resimUrl: json['resimUrl'] ?? json['ResimUrl'] ?? json['resimurl'] ?? '',
      albumler: albumListesi,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'ad': ad, 'ulke': ulke, 'tur': tur};
}

class Album {
  final String id;
  final String baslik;
  final int yil;
  final String resimUrl; // 🖼️ Yeni eklenen alan
  final List<String> sarkilar;

  Album({
    required this.id,
    required this.baslik,
    required this.yil,
    required this.resimUrl, // Constructor'a eklendi
    required this.sarkilar,
  });

  factory Album.fromJson(Map<String, dynamic> json) {
    var list = json['sarkilar'] as List? ?? [];
    List<String> sarkiListesi = list.map((i) => i.toString()).toList();

    return Album(
      id: json['id'] ?? '',
      baslik: json['baslik'] ?? '',
      yil: json['yil'] ?? 0,
      // .NET API genelde JSON dönerken baş harfi küçültür (camelCase).
      // Her ihtimale karşı iki alternatifi de kontrol ediyoruz:
      resimUrl: json['resimUrl'] ?? json['ResimUrl'] ?? '',
      sarkilar: sarkiListesi,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'baslik': baslik,
    'yil': yil,
    'resimUrl': resimUrl, // JSON çıktı alınırken de gönderilsin
  };
}