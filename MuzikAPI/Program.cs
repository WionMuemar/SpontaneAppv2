using MuzikApi.Services;



var builder = WebApplication.CreateBuilder(args);



// 1. XML Desteðini ve Controller'larý ekle (ESKÝ AddControllers SÝLÝNDÝ)

builder.Services.AddControllers()

    .AddXmlSerializerFormatters();// XML Input/Output desteði için kritik!


builder.WebHost.ConfigureKestrel(options =>
{
    options.AllowAlternateSchemes = true;
});



// 2. Flutter ve dýþ eriþim için CORS politikasýný ekle

builder.Services.AddCors(options =>

{
    options.AddPolicy("AllowAll",
        policy => policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader());
});



builder.Services.AddScoped<XmlService>();
builder.Services.AddScoped<KullaniciService>();


builder.Services.AddEndpointsApiExplorer();

builder.Services.AddSwaggerGen();



var app = builder.Build();



// Configure the HTTP request pipeline.

if (app.Environment.IsDevelopment())

{
    app.UseSwagger();
    app.UseSwaggerUI();
    app.UseDeveloperExceptionPage();

}

// 3. CORS Politikasýný aktif et (Mutlaka HttpsRedirection ve Authorization arasýnda olsun)

//app.UseHttpsRedirection();//

app.UseCors("AllowAll");

app.UseAuthorization();

app.MapControllers();

app.Run();