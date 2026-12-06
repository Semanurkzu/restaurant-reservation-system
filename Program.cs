using Microsoft.AspNetCore.DataProtection;
using Microsoft.EntityFrameworkCore;
using RestaurantReservationSystem.Data;
using RestaurantReservationSystem.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();

// SQLite veritabanı: proje klasöründeki ahenk.db dosyası
var dbPath = Path.Combine(builder.Environment.ContentRootPath, "ahenk.db");
builder.Services.AddDbContext<AhenkDbContext>(options => options.UseSqlite($"Data Source={dbPath}"));
builder.Services.AddScoped<ReservationStore>();
builder.Services.AddDataProtection()
    .PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(builder.Environment.ContentRootPath, ".keys")))
    .SetApplicationName("RestaurantReservationSystem");

var app = builder.Build();

// Veritabanı yoksa tabloları oluştur ve örnek kayıtları ekle
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AhenkDbContext>();
    db.Database.EnsureCreated();
    AhenkDbContext.Seed(db);
}

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseRouting();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");


app.Run();
