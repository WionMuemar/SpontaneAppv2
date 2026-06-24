using System.Xml;
using System.Xml.Schema;
using System.Xml.Serialization;
using System.Xml.Xsl;
using MuzikApi.Models;

namespace MuzikApi.Services
{
    public class KullaniciService
    {
        private readonly string _xmlPath;
        private readonly string _xsdPath;
        private readonly XmlSerializer _serializer;

        public KullaniciService()
        {
            _xmlPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "Kullanicilar.xml");
            _xsdPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "Kullanicilar.xsd");
            _serializer = new XmlSerializer(typeof(KullaniciArsivi));

            if (!File.Exists(_xmlPath)) VeritabaniOlustur();
        }

        private void VeritabaniOlustur()
        {
            var arsiv = new KullaniciArsivi();
            arsiv.Kullanicilar.Add(new Kullanici { Ad = "Yönetici", Email = "admin@spontane.com", Sifre = "admin123", Rol = "Admin" });
            DosyaYaz(arsiv);
        }

        private KullaniciArsivi DosyaOku()
        {
            lock (_xmlPath)
            {
                XmlReaderSettings settings = new XmlReaderSettings();
                settings.Schemas.Add(null, _xsdPath);
                settings.ValidationType = ValidationType.Schema;
                // Şema hatası fırlatması için:
                settings.ValidationEventHandler += (sender, e) => throw new Exception($"XSD Hatası: {e.Message}");

                using var reader = XmlReader.Create(_xmlPath, settings);
                return (KullaniciArsivi)_serializer.Deserialize(reader)!;
            }
        }

        private void DosyaYaz(KullaniciArsivi arsiv)
        {
            lock (_xmlPath)
            {
                using var writer = new StreamWriter(_xmlPath);
                _serializer.Serialize(writer, arsiv);
            }
        }

        public AuthCevap Kaydet(RegisterIstegi istek)
        {
            var arsiv = DosyaOku();
            if (arsiv.Kullanicilar.Any(k => k.Email.Equals(istek.Email, StringComparison.OrdinalIgnoreCase)))
                return new AuthCevap { Mesaj = "E-posta zaten kayıtlı." };

            string atanacakRol = istek.Email.ToLower().Contains("admin") ? "Admin" : "User";
            var yeni = new Kullanici { Ad = atanacakRol == "Admin" ? "" : istek.Ad, Email = istek.Email, Sifre = istek.Sifre, Rol = atanacakRol };

            arsiv.Kullanicilar.Add(yeni);
            DosyaYaz(arsiv); // XSD'ye uymayan bir şey varsa burada Exception fırlatır
            return new AuthCevap { Ad = yeni.Ad, Email = yeni.Email, Rol = yeni.Rol, Mesaj = "Kayıt başarılı." };
        }

        public AuthCevap GirisYap(LoginIstegi istek)
        {
            var arsiv = DosyaOku();
            var kullanici = arsiv.Kullanicilar.FirstOrDefault(k => k.Email.Equals(istek.Email, StringComparison.OrdinalIgnoreCase) && k.Sifre == istek.Sifre);
            if (kullanici == null) return new AuthCevap { Mesaj = "Hatalı giriş." };
            return new AuthCevap { Ad = kullanici.Ad, Email = kullanici.Email, Rol = kullanici.Rol, Favoriler = kullanici.Favoriler, Mesaj = "Giriş başarılı." };
        }

        public List<string> FavoriGuncelle(FavoriIstegi istek)
        {
            var arsiv = DosyaOku();
            var kullanici = arsiv.Kullanicilar.FirstOrDefault(k => k.Email == istek.Email);
            if (kullanici == null) return new List<string>();

            if (kullanici.Favoriler.Contains(istek.SarkiAd))
                kullanici.Favoriler.Remove(istek.SarkiAd);
            else
                kullanici.Favoriler.Add(istek.SarkiAd);

            DosyaYaz(arsiv);
            return kullanici.Favoriler;
        }

        public string RaporUret()
        {
            string xsltPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "Kullanicilar.xslt");
            XslCompiledTransform transform = new XslCompiledTransform();
            transform.Load(xsltPath);

            using (MemoryStream ms = new MemoryStream())
            {
                // Kullanicilar.xml dosyasını kullanarak dönüştür
                using (XmlReader reader = XmlReader.Create(_xmlPath))
                {
                    transform.Transform(reader, null, ms);
                }
                ms.Position = 0;
                using (StreamReader sr = new StreamReader(ms, System.Text.Encoding.UTF8))
                {
                    return sr.ReadToEnd();
                }
            }
        }
    }
}