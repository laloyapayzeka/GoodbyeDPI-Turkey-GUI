using System.Windows;

namespace Hub.Modules.GoodbyeDpi;

public sealed class GoodbyeDpiModule : IModule
{
    public string Title => "GoodbyeDPI";

    public bool Active { get; private set; }
    public bool AutoStart { get; private set; } = true;
    public Profile Profile { get; private set; } = Profile.All[0];
    public bool Busy => Volatile.Read(ref _busy) > 0;
    public string? Error { get; private set; }

    public event Action? Changed;
    Timer? _poll;
    int _pending; // süren işlem varken yoklama hizmetin ara durumunu arayüze taşımasın
    int _busy;
    bool _savedAutoStart = true;
    Profile _savedProfile = Profile.All[0];
    readonly SemaphoreSlim _gate = new(1, 1);

    public void Start()
    {
        _ = Task.Run(async () =>
        {
            await _gate.WaitAsync();
            try
            {
                Refresh(notify: true, skipIfPending: true);
                if (Volatile.Read(ref _pending) == 0) MigrateEnginePath();
            }
            finally { _gate.Release(); }
        });
        _poll = new Timer(_ => Poll(), null, 2500, 2500);
    }

    public void Stop() => _poll?.Dispose();

    public FrameworkElement CreatePage() => new GoodbyeDpiPage(this);

    void Poll()
    {
        if (Volatile.Read(ref _pending) != 0) return;
        if (!_gate.Wait(0)) return;
        try { Refresh(notify: true, skipIfPending: true); }
        finally { _gate.Release(); }
    }

    void Refresh(bool notify = true, bool skipIfPending = false)
    {
        try
        {
            if (skipIfPending && Volatile.Read(ref _pending) != 0) return;
            bool active = Svc.IsActive(), auto = AutoStart;
            var profile = Profile;
            var exists = Svc.Exists();
            if (exists)
            {
                auto = Svc.StartType() == 2;
                profile = Profile.FromArgs(Svc.ArgsOf(Svc.ImagePath()));
            }
            if (skipIfPending && Volatile.Read(ref _pending) != 0) return;
            var changed = active != Active || auto != AutoStart || profile != Profile;
            Active = active;
            AutoStart = auto;
            Profile = profile;
            if (exists)
            {
                _savedAutoStart = auto;
                _savedProfile = profile;
            }
            if (notify && changed) Changed?.Invoke();
        }
        catch { /* yenileme hatası süreci çökertmesin */ }
    }

    /// <summary>
    /// Hizmet eski bir klasördeki goodbyedpi.exe'yi gösteriyorsa arayüzün kendi kopyasına yönlendirir.
    /// Çalışan hizmete dokunmaz; yeni yol bir sonraki başlatmada geçerli olur.
    /// </summary>
    void MigrateEnginePath()
    {
        try
        {
            if (!Svc.Exists() || !File.Exists(Svc.EnginePath)) return;
            if (string.Equals(Svc.ExeOf(Svc.ImagePath()), Svc.EnginePath, StringComparison.OrdinalIgnoreCase)) return;
            Svc.Configure(Profile, AutoStart);
        }
        catch { /* bir sonraki açma/kapamada Configure zaten yeniden dener */ }
    }

    public void SetActive(bool want)
    {
        if (Busy) return;
        var p = Profile;
        var auto = AutoStart;
        if (want) RunOp(() => { Svc.Configure(p, auto); Svc.Start(); }, busy: true);
        else RunOp(Svc.Stop, busy: true);
    }

    public void SetAutoStart(bool want)
    {
        if (Busy) return;
        AutoStart = want;
        var p = Profile;
        RunOp(() => Svc.Configure(p, want), rollback: () => AutoStart = _savedAutoStart);
    }

    public void SetProfile(Profile p)
    {
        if (Busy || p.Args == Profile.Args) return;
        var wasActive = Active;
        var auto = AutoStart;
        Profile = p;
        // Sadece çalışan hizmeti yeniden başlatmak uzun sürer; kayıt anında biter ve arayüzde görünmez.
        RunOp(() =>
        {
            Svc.Configure(p, auto);
            if (wasActive) { Svc.Stop(); Svc.Start(); }
        }, busy: wasActive, rollback: () => Profile = _savedProfile);
    }

    /// <summary>
    /// Hizmet işlemlerini sırayla çalıştırır. <paramref name="busy"/> ise işlem süresince
    /// "meşgul" gösterilir; değilse (kısa kayıtlar) arayüz hiç değişmez, titremez.
    /// </summary>
    async void RunOp(Action work, bool busy = false, Action? rollback = null)
    {
        Interlocked.Increment(ref _pending);
        if (busy) Interlocked.Increment(ref _busy);
        try
        {
            var hadError = Error != null;
            Error = null;
            if (busy || hadError) Changed?.Invoke();

            await _gate.WaitAsync();
            try
            {
                await Task.Run(() =>
                {
                    try { work(); }
                    catch (Exception ex)
                    {
                        Error = ex.Message;
                        rollback?.Invoke();
                    }
                    Refresh(notify: false);
                });
            }
            finally { _gate.Release(); }
        }
        finally
        {
            if (busy) Interlocked.Decrement(ref _busy);
            Interlocked.Decrement(ref _pending);
            Changed?.Invoke();
        }
    }
}
