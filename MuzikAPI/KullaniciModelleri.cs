using System.Xml.Serialization;
using System.Collections.Generic;

namespace MuzikApi.Models
{
    [XmlRoot("KullaniciArsivi")]
    public class KullaniciArsivi
    {
        [XmlElement("Kullanici")]
        public List<Kullanici> Kullanicilar { get; set; } = new List<Kullanici>();
    }

    public class Kullanici
    {
        [XmlElement("Ad")]
        public string Ad { get; set; } = string.Empty;

        [XmlElement("Email")]
        public string Email { get; set; } = string.Empty;

        [XmlElement("Sifre")]
        public string Sifre { get; set; } = string.Empty;

        [XmlElement("Rol")]
        public string Rol { get; set; } = "User";

        [XmlArray("Favoriler")]
        [XmlArrayItem("SarkiAd")]
        public List<string> Favoriler { get; set; } = new List<string>();
    }

    // Arayüzden gelen istekler için DTO'lar
    public class RegisterIstegi
    {
        public string Ad { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Sifre { get; set; } = string.Empty;
    }

    public class LoginIstegi { public string Email { get; set; } = string.Empty; public string Sifre { get; set; } = string.Empty; }

    public class FavoriIstegi { public string Email { get; set; } = string.Empty; public string SarkiAd { get; set; } = string.Empty; }

    public class AuthCevap
    {
        public string Ad { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Rol { get; set; } = string.Empty;
        public List<string> Favoriler { get; set; } = new List<string>();
        public string Mesaj { get; set; } = string.Empty;
    }
}