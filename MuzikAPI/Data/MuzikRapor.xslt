<?xml version="1.0" encoding="utf-8"?>

<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

	<xsl:output method="html" encoding="UTF-8" indent="yes"/>

	<xsl:template match="/">

		<html>

			<head>

				<title>Müzik Arşivi</title>

			</head>

			<body style="font-family:Segoe UI, Arial; margin:40px; background-color:#f4f7f6">

				<h2 style="color:#2c3e50; text-align:center;">🎵 Müzik Arşivi Yönetim Raporu</h2>

				<table border="1" style="width:100%; border-collapse: collapse; background-color:white; box-shadow: 0 5px 15px rgba(0,0,0,0.1);">

					<tr style="background-color:#2980b9; color:white; text-align:left;">

						<th style="padding:12px;">Sanatçı</th>

						<th style="padding:12px;">Ülke</th>

						<th style="padding:12px;">Tür</th>

						<th style="padding:12px;">Albümler</th>

					</tr>

					<xsl:for-each select="MuzikArsivi/Sanatçı">

						<tr style="border-bottom: 1px solid #dddddd;">

							<td style="padding:12px; font-weight:bold; color:#34495e;">

								<xsl:value-of select="Ad"/>

							</td>

							<td style="padding:12px;">

								<xsl:value-of select="Ulke"/>

							</td>

							<td style="padding:12px;">

								<span style="background-color:#ecf0f1; padding:4px 8px; border-radius:4px; font-size:10pt;">

									<xsl:value-of select="@tur"/>

								</span>

							</td>

							<td style="padding:12px;">

								<xsl:for-each select="Albumler/Album">

									<xsl:value-of select="Baslik"/>

									<xsl:if test="position() != last()">, </xsl:if>

								</xsl:for-each>

							</td>

						</tr>

					</xsl:for-each>

				</table>

				<p style="margin-top:20px; font-size:10pt; color:#7f8c8d;">

					* Bu rapor <strong>XML ve XSLT</strong> teknolojisi kullanılarak dinamik olarak üretilmiştir.

				</p>

			</body>

		</html>

	</xsl:template>

</xsl:stylesheet>