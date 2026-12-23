using System.ComponentModel;
using System.Diagnostics;
using System.ServiceProcess;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Hub.Modules.GoodbyeDpi;

public sealed record Profile(string Name, string Hint, string Args)
{
    const string Dns = "--dns-addr 77.88.8.8 --dns-port 1253 --dnsv6-addr 2a02:6b8::feed:0ff --dnsv6-port 1253";

    // Paketteki service_install_dnsredir_turkey*.cmd dosyalarıyla birebir aynı parametreler
    public static readonly Profile[] All =
    [
        new("Standart",     "Önerilen · Yandex DNS",    "-5 --set-ttl 5 " + Dns),
        new("Alternatif 1", "Superonline",              "--set-ttl 3"),
        new("Alternatif 2", "Superonline",              "-5"),
        new("Alternatif 3", "Superonline · Yandex DNS", "--set-ttl 3 " + Dns),
        new("Alternatif 4", "Superonline · Yandex DNS", "-5 " + Dns),
        new("Alternatif 5", "Superonline · Yandex DNS", "-9 " + Dns),
        new("Alternatif 6", "Superonline",              "-9"),
    ];

    static string Normalize(string? s) => Regex.Replace(s ?? "", @"\s+", " ").Trim();

    public static Profile FromArgs(string args)
    {
        var n = Normalize(args);
        return All.FirstOrDefault(p => p.Args == n) ?? new("Özel", "Elle ayarlanmış parametreler", n);
    }
}

/// <summary>"GoodbyeDPI" Windows hizmetini yönetir (yönetici yetkisi gerekir).</summary>
static class Svc
{
    public const string Name = "GoodbyeDPI";

    static string EngineDir => Path.Combine(AppContext.BaseDirectory, "engine", "goodbyedpi",
        Environment.Is64BitOperatingSystem ? "x86_64" : "x86");

    public static string EnginePath => Path.Combine(EngineDir, "goodbyedpi.exe");

    /// <summary>Hizmetin (SYSTEM olarak) yükleyeceği klasörler ve dosyalar.</summary>
    internal static IEnumerable<string> EngineFiles()
    {
        var dir = AppContext.BaseDirectory.TrimEnd('\\');
        yield return dir;
        foreach (var part in new[] { "engine", "goodbyedpi", Path.GetFileName(EngineDir) })
            yield return dir = Path.Combine(dir, part);
        foreach (var f in Directory.GetFiles(EngineDir)) yield return f;
    }

    public static bool Exists()
    {
        try { using var sc = new ServiceController(Name); _ = sc.Status; return true; }
        catch (InvalidOperationException) { return false; }
    }

    static object? RegValue(string value)
    {
        using var k = Registry.LocalMachine.OpenSubKey(@"SYSTEM\CurrentControlSet\Services\" + Name);
        return k?.GetValue(value);
    }

    public static string? ImagePath() => RegValue("ImagePath") as string;

    // 2 = otomatik, 3 = elle, 4 = devre dışı
    public static int StartType() => RegValue("Start") is int v ? v : 3;

    static (string Exe, string Args) Split(string? imagePath)
    {
        var s = (imagePath ?? "").Trim();
        if (s.Length == 0) return ("", "");
        if (s[0] == '"')
        {
            var q = s.IndexOf('"', 1);
            return q < 0 ? (s.Trim('"'), "") : (s.Substring(1, q - 1), s.Substring(q + 1).Trim());
        }
        // Tırnaksız yollarda boşluklu klasör adları olabileceğinden ".exe" sınırından ayır.
        for (var i = 0; (i = s.IndexOf(".exe", i, StringComparison.OrdinalIgnoreCase)) >= 0; i += 4)
        {
            var end = i + 4;
            if (end == s.Length || char.IsWhiteSpace(s[end]))
                return (s.Substring(0, end), s.Substring(end).Trim());
        }
        var sp = s.IndexOf(' ');
        return sp < 0 ? (s, "") : (s.Substring(0, sp), s.Substring(sp + 1).Trim());
    }

    public static string ArgsOf(string? imagePath) => Split(imagePath).Args;
    public static string ExeOf(string? imagePath) => Split(imagePath).Exe;

    public static bool ServiceRunning()
    {
        try
        {
            using var sc = new ServiceController(Name);
            return sc.Status is ServiceControllerStatus.Running or ServiceControllerStatus.StartPending;
        }
        catch (InvalidOperationException) { return false; }
    }

    static Process[] Engines() => Process.GetProcessesByName("goodbyedpi");

    static bool AnyEngineRunning()
    {
        var procs = Engines();
        try { return procs.Length > 0; }
        finally { foreach (var p in procs) p.Dispose(); }
    }

    // Hizmet ya da elle başlatılmış bir goodbyedpi.exe çalışıyor mu?
    public static bool IsActive() => ServiceRunning() || AnyEngineRunning();

    static void KillEngines()
    {
        Process[] procs;
        try { procs = Engines(); }
        catch { return; }
        foreach (var p in procs)
        {
            using (p)
            {
                try { p.Kill(); p.WaitForExit(3000); } catch { }
            }
        }
    }

    static string Quote(string s)
    {
        var sb = new StringBuilder(s.Length + 2).Append('"');
        var bs = 0;
        foreach (var c in s)
        {
            if (c == '\\') { bs++; continue; }
            if (c == '"') { sb.Append('\\', bs * 2 + 1).Append('"'); bs = 0; continue; }
            if (bs > 0) { sb.Append('\\', bs); bs = 0; }
            sb.Append(c);
        }
        if (bs > 0) sb.Append('\\', bs * 2);
        return sb.Append('"').ToString();
    }

    static void Sc(string args)
    {
        var psi = new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "sc.exe"), args)
        {
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardOutput = true,
        };
        using var p = Process.Start(psi)!;
        p.StandardOutput.ReadToEnd();
        p.WaitForExit();
        // sc.exe hata metnini stdout'a yazar; çıkış kodu Windows hata kodudur.
        if (p.ExitCode != 0) throw new Exception(new Win32Exception(p.ExitCode).Message);
    }

    // Hizmeti bu klasördeki goodbyedpi.exe'yi ve seçili profili kullanacak şekilde kurar/günceller.
    public static void Configure(Profile profile, bool autoStart)
    {
        if (!File.Exists(EnginePath)) throw new Exception("goodbyedpi.exe bulunamadı:\n" + EnginePath);
        // Herkesin yazabildiği bir klasördeki exe'yi SYSTEM hizmetine bağlamak yetki yükseltmeye açık kapı olur.
        if (!Acl.AdminOnly(EngineFiles()))
            throw new Exception("Güvenlik: GoodbyeDPI dosyaları yönetici olmayan kullanıcıların değiştirebileceği bir klasörde.\n" +
                                "Programı kurulum dosyasıyla (Program Files'a) kurup oradan çalıştırın.");

        var bin = "\"" + EnginePath + "\" " + profile.Args;
        var start = autoStart ? 2 : 3;
        var startArg = autoStart ? "auto" : "demand";

        if (!Exists())
        {
            Sc($"create {Name} binPath= {Quote(bin)} start= {startArg} DisplayName= {Name}");
            Sc($"description {Name} {Quote("Turkiye icin DNS zorlamasini kaldirir. (GoodbyeDPI-Turkey GUI)")}");
            return;
        }
        if (!string.Equals(ImagePath(), bin, StringComparison.OrdinalIgnoreCase))
            Sc($"config {Name} binPath= {Quote(bin)}");
        if (StartType() != start)
            Sc($"config {Name} start= {startArg}");
    }

    public static void Start()
    {
        using (var sc = new ServiceController(Name))
        {
            var waitingStop = false;
            try
            {
                var st = sc.Status;
                if (st == ServiceControllerStatus.Running) return;
                if (st == ServiceControllerStatus.StartPending)
                {
                    sc.WaitForStatus(ServiceControllerStatus.Running, TimeSpan.FromSeconds(15));
                }
                else
                {
                    if (st == ServiceControllerStatus.StopPending)
                    {
                        waitingStop = true;
                        sc.WaitForStatus(ServiceControllerStatus.Stopped, TimeSpan.FromSeconds(15));
                        waitingStop = false;
                    }
                    KillEngines(); // elle açılmış kopyalar hizmetle çakışır
                    sc.Start();
                    sc.WaitForStatus(ServiceControllerStatus.Running, TimeSpan.FromSeconds(15));
                }
            }
            catch (InvalidOperationException ex) { throw new Exception("Hizmet başlatılamadı: " + (ex.InnerException ?? ex).Message); }
            catch (System.ServiceProcess.TimeoutException)
            {
                throw new Exception(waitingStop ? "Hizmet zamanında durmadı." : "Hizmet zamanında başlamadı.");
            }
        }
        Thread.Sleep(1200);
        if (!ServiceRunning())
            throw new Exception("GoodbyeDPI açıldı ama hemen kapandı. Başka bir profil deneyin.");
    }

    static bool IsStoppedOrMissing(ServiceController sc)
    {
        try { sc.Refresh(); return sc.Status == ServiceControllerStatus.Stopped; }
        catch (InvalidOperationException) { return true; }
    }

    public static void Stop()
    {
        try
        {
            using var sc = new ServiceController(Name);
            ServiceControllerStatus st;
            try { st = sc.Status; }
            catch (InvalidOperationException) { return; }
            if (st == ServiceControllerStatus.Stopped) return;
            try
            {
                if (st != ServiceControllerStatus.StopPending) sc.Stop();
                sc.WaitForStatus(ServiceControllerStatus.Stopped, TimeSpan.FromSeconds(15));
            }
            catch (InvalidOperationException ex)
            {
                if (IsStoppedOrMissing(sc)) return;
                throw new Exception("Hizmet durdurulamadı: " + (ex.InnerException ?? ex).Message);
            }
            catch (System.ServiceProcess.TimeoutException) { }
        }
        finally
        {
            KillEngines();
        }
    }
}
