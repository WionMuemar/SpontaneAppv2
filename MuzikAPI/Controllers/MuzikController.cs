using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using MuzikApi.Models;
using MuzikApi.Services;

namespace MuzikApi.Controllers
{
    [ApiController]
    [Route("api/v1/[controller]")]
    public class MuzikController : ControllerBase
    {
        private readonly XmlService _xmlService;
        private readonly KullaniciService _kullaniciService;
        public MuzikController(XmlService xmlService, KullaniciService kullaniciService)
        {
            _xmlService = xmlService;
            _kullaniciService = kullaniciService;
        }

        // 1. TÜM ARŞİVİ GETİR
        [HttpGet]
        public IActionResult GetirHepsi()
        {
            try
            {
                var arsiv = _xmlService.VerileriGetir();
                return Ok(arsiv);
            }
            catch (Exception ex)
            {
                return BadRequest(new { mesaj = ex.Message });
            }
        }

        // 2. ID'YE GÖRE GETİR
        [HttpGet("{id}")]
        public IActionResult GetirById(string id)
        {
            var arsiv = _xmlService.VerileriGetir();
            if (arsiv?.Sanatcilar == null) return NotFound("Arşiv veya sanatçı listesi boş.");

            var sonuc = arsiv.Sanatcilar.FirstOrDefault(s => s != null && s.Id == id);

            if (sonuc == null)
                return NotFound($"{id} numaralı sanatçı bulunamadı.");

            return Ok(sonuc);
        }

        // 3. YENİ KAYIT EKLE (POST) - GELİŞMİŞ ID KONTROLÜ
        [HttpPost]
        public IActionResult Ekle([FromBody] Sanatci yeniSanatci)
        {
            if (yeniSanatci == null) return BadRequest("Geçersiz sanatçı verisi.");

            if (!Request.Headers.TryGetValue("X-User-Role", out var role) || role != "Admin")
                return Unauthorized("Bu işlem için yetkiniz yok.");

            try
            {
                var arsiv = _xmlService.VerileriGetir();
                if (arsiv.Sanatcilar == null) arsiv.Sanatcilar = new List<Sanatci>();

                // A. Sanatçı ID Kontrolü
                if (arsiv.Sanatcilar.Any(s => s != null && s.Id != null && s.Id.Trim().Equals(yeniSanatci.Id?.Trim(), StringComparison.OrdinalIgnoreCase)))
                {
                    return BadRequest($"HATA: {yeniSanatci.Id} ID'li sanatçı zaten mevcut!");
                }

                // B. Albüm ID Kontrolü
                var mevcutAlbumIdleri = arsiv.Sanatcilar
                    .Where(s => s?.Albumler != null)
                    .SelectMany(s => s.Albumler)
                    .Where(a => a != null && a.Id != null)
                    .Select(a => a.Id)
                    .ToList();

                if (yeniSanatci.Albumler != null)
                {
                    foreach (var yeniAlbum in yeniSanatci.Albumler)
                    {
                        if (yeniAlbum != null && mevcutAlbumIdleri.Contains(yeniAlbum.Id))
                        {
                            return BadRequest($"HATA: {yeniAlbum.Id} ID'li albüm zaten başka bir yerde kayıtlı!");
                        }
                    }
                }
                else
                {
                    yeniSanatci.Albumler = new List<Album>();
                }

                arsiv.Sanatcilar.Add(yeniSanatci);
                _xmlService.VeriKaydet(arsiv);

                return Ok(new { mesaj = "Sanatçı ve albümleri başarıyla eklendi.", id = yeniSanatci.Id });
            }
            catch (Exception ex)
            {
                return BadRequest("Ekleme hatası: " + ex.Message);
            }
        }

        // 4. KAYIT GÜNCELLEME (PUT)
        [HttpPut("{id}")]
        public IActionResult Guncelle(string id, [FromQuery] string alan, [FromQuery] string deger)
        {
            try
            {
                _xmlService.AlanGuncelle(id, alan, deger);
                return Ok($"{id} ID'li kaydın {alan} bilgisi başarıyla güncellendi.");
            }
            catch (Exception ex)
            {
                return BadRequest("Güncelleme hatası: " + ex.Message);
            }
        }

        // 5. SANATÇIYA YENİ ALBÜM EKLE
        [HttpPost("{sanatciId}/albumler")]
        public IActionResult AlbumEkle(string sanatciId, [FromBody] Album yeniAlbum)
        {
            if (yeniAlbum == null) return BadRequest("Geçersiz albüm verisi.");

            try
            {
                var arsiv = _xmlService.VerileriGetir();
                var sanatci = arsiv.Sanatcilar.FirstOrDefault(s => s != null && s.Id == sanatciId);
                if (sanatci == null) return NotFound("Sanatçı bulunamadı.");

                if (sanatci.Albumler == null) sanatci.Albumler = new List<Album>();

                // Global Albüm ID Kontrolü
                if (arsiv.Sanatcilar.Where(s => s?.Albumler != null).SelectMany(s => s.Albumler).Any(a => a != null && a.Id == yeniAlbum.Id))
                    return BadRequest($"{yeniAlbum.Id} ID'li albüm zaten mevcut!");

                sanatci.Albumler.Add(yeniAlbum);
                _xmlService.VeriKaydet(arsiv);
                return Ok($"'{yeniAlbum.Baslik}' albümü {sanatci.Ad} listesine eklendi.");
            }
            catch (Exception ex) { return BadRequest(ex.Message); }
        }

        // 5.1 ALBÜME ŞARKI EKLE (Doğrudan Album ID ile)
        [HttpPost("albumler/{albumId}/sarkilar")]
        public IActionResult SarkiEkleDirect(string albumId, [FromBody] string sarkiAdi)
        {
            try
            {
                var arsiv = _xmlService.VerileriGetir();
                var album = arsiv.Sanatcilar
                    .Where(s => s?.Albumler != null)
                    .SelectMany(s => s.Albumler)
                    .FirstOrDefault(a => a != null && a.Id == albumId);

                if (album == null) return NotFound("Albüm bulunamadı.");
                if (string.IsNullOrWhiteSpace(sarkiAdi)) return BadRequest("Şarkı adı boş olamaz.");

                if (album.Sarkilar == null) album.Sarkilar = new List<string>();

                album.Sarkilar.Add(sarkiAdi);
                _xmlService.VeriKaydet(arsiv);
                return Ok($"'{album.Baslik}' albümüne '{sarkiAdi}' şarkısı eklendi.");
            }
            catch (Exception ex) { return BadRequest(ex.Message); }
        }

        // 6. KAYIT SİLME
        [HttpDelete("{id}")]
        public IActionResult Sil(string id)
        {
            if (!Request.Headers.TryGetValue("X-User-Role", out var role) || role != "Admin")
                return Unauthorized("Bu işlem için yetkiniz yok.");

            try
            {
                if (_xmlService.VeriSil(id))
                    return Ok($"{id} başarıyla silindi.");

                return NotFound($"{id} bulunamadı.");
            }
            catch (Exception ex)
            {
                return BadRequest("Silme hatası: " + ex.Message);
            }
        }

        // 7. RAPOR VE SORGULAMA
        [HttpGet("rapor")]
        public IActionResult GetirHtmlRapor() => Content(_xmlService.RaporUret(), "text/html");
        
        [HttpGet("rapor/kullanici")]
        public IActionResult GetirKullaniciRapor() => Content(_kullaniciService.RaporUret(), "text/html");

        [HttpGet("xpath")]
        public IActionResult GetirXpath([FromQuery] string sorgu) => Ok(_xmlService.XpathSorgusuYap(sorgu));

        // 8. DIŞ API ENTEGRASYONU
        [HttpGet("gunun-onerisi")]
        public async Task<IActionResult> GetirGununOnerisi()
        {
            string tavsiye = await _xmlService.DisApidenTavsiyeAl();
            var arsiv = _xmlService.VerileriGetir();
            if (arsiv.Sanatcilar == null) arsiv.Sanatcilar = new List<Sanatci>();

            var sponsorluHaber = new Sanatci
            {
                Ad = "Günün İlhamı",
                Ulke = "Dünya",
                Tur = "Tavsiye",
                Id = "S999",
                Albumler = new List<Album> { new Album { Id = "A999", Baslik = tavsiye, Yil = 2026, Sarkilar = new List<string>() } }
            };

            arsiv.Sanatcilar.Insert(0, sponsorluHaber);
            return Ok(arsiv);
        }
    }
}