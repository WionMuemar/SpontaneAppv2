using System;
using System.IO;
using System.Xml;
using System.Xml.Schema;
using System.Xml.Serialization;
using System.Xml.Xsl;
using System.Text.Json;
using System.Xml.Linq;
using System.Xml.XPath;
using System.Text;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using MuzikApi.Models;

namespace MuzikApi.Services
{
    public class XmlService
    {
        private readonly string _xmlPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "MuzikArsivi.xml");
        private readonly string _xsdPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "MuzikArsivi.xsd");

        private XmlReaderSettings GetDtdSettings()
        {
            return new XmlReaderSettings
            {
                DtdProcessing = DtdProcessing.Parse,
                XmlResolver = new XmlUrlResolver()
            };
        }

        public MuzikArsivi VerileriGetir()
        {
            try
            {
                string xmlContent = File.ReadAllText(_xmlPath, System.Text.Encoding.UTF8).Trim();
                Dogrula(xmlContent);

                XmlSerializer serializer = new XmlSerializer(typeof(MuzikArsivi));
                using (StringReader reader = new StringReader(xmlContent))
                {
                    return (MuzikArsivi)serializer.Deserialize(reader)!;
                }
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[KRİTİK HATA] XML Okuma: {ex.Message}");
                throw;
            }
        }

        public bool VeriSil(string id)
        {
            var arsiv = VerileriGetir();
            var hedef = arsiv.Sanatcilar.FirstOrDefault(s => s.Id == id);

            if (hedef != null)
            {
                arsiv.Sanatcilar.Remove(hedef);
                VeriKaydet(arsiv);
                return true;
            }
            return false;
        }

        public void AlanGuncelle(string id, string alan, string deger)
        {
            if (string.IsNullOrWhiteSpace(deger))
                throw new Exception("HATA: Güncellenecek değer boş bırakılamaz!");

            var arsiv = VerileriGetir();
            var hedef = arsiv.Sanatcilar.FirstOrDefault(s => s.Id == id);
            if (hedef == null) throw new Exception("Sanatçı bulunamadı.");

            switch (alan.ToLower())
            {
                case "ad": hedef.Ad = deger; break;
                case "ulke": hedef.Ulke = deger; break;
                case "tur": hedef.Tur = deger; break;
                default: throw new Exception("Geçersiz alan! (ad, ulke, tur)");
            }
            VeriKaydet(arsiv);
        }

        public void Dogrula(string xmlIcerigi)
        {
            if (string.IsNullOrWhiteSpace(xmlIcerigi)) return;

            int declIndex = xmlIcerigi.IndexOf("<?xml");
            if (declIndex > 0) xmlIcerigi = xmlIcerigi.Substring(declIndex);

            XmlReaderSettings settings = GetDtdSettings();
            settings.Schemas.Add(null, _xsdPath);
            settings.ValidationType = ValidationType.Schema;
            settings.ValidationEventHandler += (sender, e) => {
                if (e.Severity == XmlSeverityType.Error) throw new Exception("XSD Doğrulama Hatası: " + e.Message);
            };

            using (var reader = XmlReader.Create(new StringReader(xmlIcerigi.Trim()), settings))
            {
                while (reader.Read()) { }
            }
        }

        public void VeriKaydet(MuzikArsivi arsiv)
        {
            var serializer = new XmlSerializer(typeof(MuzikArsivi));
            var utf8WithoutBom = new System.Text.UTF8Encoding(false);

            var settings = new XmlWriterSettings
            {
                Encoding = utf8WithoutBom,
                Indent = true,
                OmitXmlDeclaration = false
            };

            XmlSerializerNamespaces ns = new XmlSerializerNamespaces();
            ns.Add("", "");

            using (var ms = new MemoryStream())
            {
                using (var writer = XmlWriter.Create(ms, settings))
                {
                    serializer.Serialize(writer, arsiv, ns);
                }

                string yeniXml = utf8WithoutBom.GetString(ms.ToArray());
                Dogrula(yeniXml);
                File.WriteAllBytes(_xmlPath, ms.ToArray());
            }
        }

        public List<string> XpathSorgusuYap(string xpathSorgusu)
        {
            xpathSorgusu = System.Net.WebUtility.UrlDecode(xpathSorgusu);
            var sonuclar = new List<string>();
            try
            {
                XmlDocument doc = new XmlDocument();
                using (XmlReader reader = XmlReader.Create(_xmlPath, GetDtdSettings()))
                {
                    doc.Load(reader);
                    var nav = doc.CreateNavigator();
                    var result = nav!.Evaluate(xpathSorgusu);

                    if (result is System.Xml.XPath.XPathNodeIterator iterator)
                    {
                        while (iterator.MoveNext())
                        {
                            if (iterator.Current != null) sonuclar.Add(iterator.Current.Value);
                        }
                    }
                    else if (result != null)
                    {
                        sonuclar.Add(result.ToString()!);
                    }
                }
                return sonuclar;
            }
            catch (Exception ex) { return new List<string> { $"Hata: {ex.Message}" }; }
        }

        public string RaporUret()
        {
            string xsltPath = Path.Combine(Directory.GetCurrentDirectory(), "Data", "MuzikRapor.xslt");
            XslCompiledTransform transform = new XslCompiledTransform();
            transform.Load(xsltPath);

            using (MemoryStream ms = new MemoryStream())
            {
                using (XmlReader reader = XmlReader.Create(_xmlPath, GetDtdSettings()))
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

        public async Task<string> DisApidenTavsiyeAl()
        {
            using (HttpClient client = new HttpClient())
            {
                try
                {
                    var response = await client.GetStringAsync("https://api.adviceslip.com/advice");
                    using (JsonDocument doc = JsonDocument.Parse(response))
                    {
                        return doc.RootElement.GetProperty("slip").GetProperty("advice").GetString() ?? "Müzik ruhun gıdasıdır!";
                    }
                }
                catch { return "Müzik ruhun gıdasıdır!"; }
            }
        }

        public string XsltDonustur(string xmlPath, string xsltPath)
        {
            if (!File.Exists(xmlPath) || !File.Exists(xsltPath))
            {
                throw new FileNotFoundException("Dönüşüm için gerekli XML veya XSLT dosyası bulunamadı.");
            }

            using (var stringWriter = new StringWriter())
            {
                using (var xmlReader = XmlReader.Create(xmlPath))
                {
                    var xslt = new XslCompiledTransform();
                    xslt.Load(xsltPath);
                    xslt.Transform(xmlReader, null, stringWriter);
                }
                return stringWriter.ToString();
            }
        }
    }
}