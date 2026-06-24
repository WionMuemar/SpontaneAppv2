using Microsoft.AspNetCore.Mvc;
using MuzikApi.Models;
using MuzikApi.Services;

namespace MuzikApi.Controllers
{
    [ApiController]
    [Route("api/v1/[controller]")]
    public class AuthController : ControllerBase
    {
        private readonly KullaniciService _kullaniciService;

        public AuthController()
        {
            _kullaniciService = new KullaniciService();
        }

        [HttpPost("register")]
        public IActionResult Register([FromBody] RegisterIstegi istek) // BURASI DEĞİŞTİ
        {
            var sonuc = _kullaniciService.Kaydet(istek); // BURASI DEĞİŞTİ
            if (string.IsNullOrEmpty(sonuc.Email))
            {
                return BadRequest(new { mesaj = sonuc.Mesaj });
            }
            return Ok(sonuc);
        }

        [HttpPost("login")]
        public IActionResult Login([FromBody] LoginIstegi istek)
        {
            var sonuc = _kullaniciService.GirisYap(istek);
            if (string.IsNullOrEmpty(sonuc.Email))
            {
                return Unauthorized(new { mesaj = sonuc.Mesaj });
            }
            return Ok(sonuc);
        }

        [HttpPost("favori")]
        public IActionResult FavoriGuncelle([FromBody] FavoriIstegi istek)
        {
            var guncelFavoriler = _kullaniciService.FavoriGuncelle(istek);
            return Ok(guncelFavoriler);
        }
    }
}