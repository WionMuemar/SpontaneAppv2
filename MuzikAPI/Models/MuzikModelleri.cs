using System.Xml.Serialization;
using System.Collections.Generic;

namespace MuzikApi.Models
{
    // Kök element şemadakiyle birebir eşleşmeli: <MuzikArsivi>
    [XmlRoot("MuzikArsivi")]
    public class MuzikArsivi
    {
        // XSD dosyanızda element adı Türkçe karakterli: <Sanatçı>
        [XmlElement("Sanatçı")]
        public List<Sanatci> Sanatcilar { get; set; } = new List<Sanatci>();
    }

    public class Sanatci
    {
        // XSD'de id bir attribute'dur: <xs:attribute name="id" .../>
        [XmlAttribute("id")]
        public string Id { get; set; } = string.Empty;

        // XSD'de tur bir attribute'dur: <xs:attribute name="tur" .../>
        [XmlAttribute("tur")]
        public string Tur { get; set; } = string.Empty;

        [XmlElement("Ad")]
        public string Ad { get; set; } = string.Empty;

        [XmlElement("Ulke")]
        public string Ulke { get; set; } = string.Empty;

        [XmlElement("ResimUrl")]
        public string ResimUrl { get; set; } = string.Empty;

        [XmlArray("Albumler")]
        [XmlArrayItem("Album")]
        public List<Album> Albumler { get; set; } = new List<Album>();
    }

    public class Album
    {
        // XSD'de albüm id'si de bir attribute'dur: id="[SA][0-9]"
        [XmlAttribute("id")]
        public string Id { get; set; } = string.Empty;

        [XmlElement("Baslik")]
        public string Baslik { get; set; } = string.Empty;

        [XmlElement("Yil")]
        public int Yil { get; set; }

        [XmlElement("ResimUrl")]
        public string ResimUrl { get; set; } = string.Empty;

        [XmlArray("Sarkilar")]
        [XmlArrayItem("Sarki")]
        public List<string> Sarkilar { get; set; } = new List<string>();
    }
}