using System.Windows;
using Hub.Modules.GoodbyeDpi;

namespace Hub;

public partial class App : Application
{
    const string MutexName = @"Local\GoodbyeDPI-Turkey-GUI";
    const string ShowEventName = @"Local\GoodbyeDPI-Turkey-GUI.Show";

    Mutex? _mutex;
    EventWaitHandle? _showSignal;
    MainWindow? _window;

    /// <summary>Kenar çubuğundaki uygulamalar, sırasıyla. Yeni modül buraya eklenir.</summary>
    public IReadOnlyList<IModule> Modules { get; private set; } = [];

    public static new App Current => (App)Application.Current;

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);

        // Geliştirme için: --check-install  kurulum klasörü ve motor dosyalarının ACL güvenliğini denetler.
        if (e.Args.Contains("--check-install"))
        {
            Shutdown(Elevation.InstallIsSafe() ? 0 : 3);
            return;
        }

        // Geliştirme için: --snapshot <klasör>  her sayfayı PNG olarak kaydeder (yönetici gerekmez).
        var snap = Array.IndexOf(e.Args, "--snapshot");
        if (snap >= 0 && snap + 1 < e.Args.Length)
        {
            Modules = [new GoodbyeDpiModule()];
            _ = SnapshotAsync(e.Args[snap + 1]);
            return;
        }

        // Geliştirme için: --preview  pencereyi yönetici olmadan, modülleri başlatmadan gösterir.
        if (e.Args.Contains("--preview"))
        {
            Modules = [new GoodbyeDpiModule()];
            _window = new MainWindow();
            _window.Show();
            return;
        }

        if (!Elevation.IsAdmin)
        {
            // Kısayoldan normal yetkiyle açıldı: yönetici kopyayı UAC sormadan görevle başlat.
            // Görev yoksa (ilk açılış) bir kereliğine UAC ile yükselir; o kopya görevi kurar.
            if (!Elevation.TryRunShowTask()) Elevation.RelaunchElevated("--show");
            Shutdown();
            return;
        }

        _mutex = new Mutex(true, MutexName, out var first);
        var signal = _showSignal = new EventWaitHandle(false, EventResetMode.AutoReset, ShowEventName);
        if (!first)
        {
            // Zaten açık: penceresini öne getir ve çık.
            signal.Set();
            Shutdown();
            return;
        }

        try { Elevation.RegisterTask(); } catch { /* görev olmadan da çalışır, sadece UAC sorar */ }

        // Pencere kapanınca program da kapanır; GoodbyeDPI ayrı bir Windows hizmeti olarak çalışmaya devam eder.
        ShutdownMode = ShutdownMode.OnMainWindowClose;
        Modules = [new GoodbyeDpiModule()];
        foreach (var m in Modules) m.Start();

        new Thread(() =>
        {
            try
            {
                while (!Dispatcher.HasShutdownStarted && signal.WaitOne())
                {
                    if (Dispatcher.HasShutdownStarted) break;
                    Dispatcher.BeginInvoke(ShowWindow);
                }
            }
            catch { }
        }) { IsBackground = true }.Start();

        ShowWindow();
    }

    void ShowWindow()
    {
        if (Dispatcher.HasShutdownStarted) return;
        if (_window == null) MainWindow = _window = new MainWindow();
        _window.Show();
        if (_window.WindowState == WindowState.Minimized) _window.WindowState = WindowState.Normal;
        // Görev Zamanlayıcı'dan başlayan süreç ön plana çıkma hakkı olmayabilir; kısa süre en üste al.
        _window.Topmost = true;
        _window.Activate();
        _window.Topmost = false;
    }

    async Task SnapshotAsync(string dir)
    {
        Directory.CreateDirectory(dir);
        ShutdownMode = ShutdownMode.OnExplicitShutdown;
        try
        {
            var w = new MainWindow { WindowStartupLocation = WindowStartupLocation.Manual, Left = -4000, Top = 0, ShowActivated = false };
            w.Show();
            for (var i = 0; i < w.PageCount; i++)
            {
                w.SelectPage(i);
                await Task.Delay(1200);
                w.SaveSnapshot(Path.Combine(dir, $"page{i}.png"));
            }
        }
        catch (Exception ex)
        {
            File.WriteAllText(Path.Combine(dir, "error.txt"), ex.ToString());
        }
        Shutdown();
    }

    protected override void OnExit(ExitEventArgs e)
    {
        foreach (var m in Modules) m.Stop();
        base.OnExit(e);
    }
}
