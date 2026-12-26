using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();

// PostgreSQL veritabanı. Veritabanı database/kur.sql ile kurulur; uygulama
// yalnızca yetkileri kısıtlı "ahenk_uygulama" kullanıcısıyla bağlanır.
var connectionString = builder.Configuration.GetConnectionString("Ahenk")
    ?? throw new InvalidOperationException("appsettings.json içinde 'ConnectionStrings:Ahenk' bulunamadı.");
builder.Services.AddDbContext<AhenkDbContext>(options => options.UseNpgsql(connectionString));
builder.Services.AddScoped<ReservationStore>();
builder.Services.AddScoped<MenuStore>();
builder.Services.AddScoped<ReportStore>();
builder.Services.AddScoped<UserStore>();

// Personel girişi (çerez tabanlı). Roller: yonetici, personel
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.AccessDeniedPath = "/Account/Denied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
    });
builder.Services.AddDataProtection()
    .PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(builder.Environment.ContentRootPath, ".keys")))
    .SetApplicationName("RestaurantReservationSystem");

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
