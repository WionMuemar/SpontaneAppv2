<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
	<xsl:output method="html" encoding="UTF-8" indent="yes"/>
	<xsl:template match="/">
		<html>
			<head>
				<title>Kullanıcı Listesi</title>
			</head>
			<body style="font-family:Segoe UI, Arial; margin:40px; background-color:#f9f9f9;">
				<h2 style="color:#2c3e50; text-align:center;">👤 Kayıtlı Kullanıcılar Raporu</h2>
				<table border="1" style="width:100%; border-collapse: collapse; background-color:white; box-shadow: 0 2px 5px rgba(0,0,0,0.1);">
					<tr style="background-color:#27ae60; color:white; text-align:left;">
						<th style="padding:12px;">Ad</th>
						<th style="padding:12px;">Email</th>
						<th style="padding:12px;">Rol</th>
						<th style="padding:12px;">Favori Şarkılar</th>
					</tr>
					<xsl:for-each select="KullaniciArsivi/Kullanici">
						<tr style="border-bottom: 1px solid #eeeeee;">
							<td style="padding:12px;">
								<xsl:value-of select="Ad"/>
							</td>
							<td style="padding:12px;">
								<xsl:value-of select="Email"/>
							</td>
							<td style="padding:12px; font-weight:bold;">
								<xsl:value-of select="Rol"/>
							</td>
							<td style="padding:12px;">
								<xsl:for-each select="Favoriler/SarkiAd">
									<span style="background-color:#d5f5e3; padding:2px 6px; border-radius:3px; margin-right:5px; font-size:9pt;">
										<xsl:value-of select="."/>
									</span>
								</xsl:for-each>
							</td>
						</tr>
					</xsl:for-each>
				</table>
			</body>
		</html>
	</xsl:template>
</xsl:stylesheet>