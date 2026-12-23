using System.Windows;
using System.Windows.Automation;
using System.Windows.Automation.Peers;
using System.Windows.Controls;
using System.Windows.Input;

namespace Hub.Modules.GoodbyeDpi;

public partial class GoodbyeDpiPage : UserControl
{
    readonly GoodbyeDpiModule _m;
    readonly List<(Profile Profile, RadioButton Row)> _rows = [];
    bool _syncing;

    public GoodbyeDpiPage(GoodbyeDpiModule module)
    {
        InitializeComponent();
        _m = module;

        foreach (var p in Profile.All)
        {
            var row = new RadioButton
            {
                Style = (Style)FindResource("OptionRow"),
                GroupName = "profile",
                Content = p.Name,
                ToolTip = p.Hint,
            };
            AutomationProperties.SetHelpText(row, p.Hint);
            row.Checked += (_, _) =>
            {
                if (_syncing || _m is null) return;
                if (_m.Busy) { SyncProfiles(); return; }
                _m.SetProfile(p);
            };
            ProfileList.Children.Add(row);
            _rows.Add((p, row));
        }

        _m.Changed += () => Dispatcher.BeginInvoke(Render);
        Render();
    }

    void WithSync(Action action)
    {
        var prev = _syncing;
        _syncing = true;
        try { action(); }
        finally { _syncing = prev; }
    }

    void Render()
    {
        // Açılırken/kapanırken güç anahtarı atar; ayrı bir durum yazısı yok.
        Motion.Pulse(MainSwitch, _m.Busy);

        WithSync(() =>
        {
            // Meşgulken anahtar kullanıcının istediği konumda bekler.
            if (!_m.Busy)
            {
                MainSwitch.IsChecked = _m.Active;
                AutoSwitch.IsChecked = _m.AutoStart;
            }
            // Soluklaştırmak yerine sadece tıklamaya kapatılır.
            MainSwitch.IsHitTestVisible = AutoRow.IsHitTestVisible = ProfileList.IsHitTestVisible = !_m.Busy;

            SyncProfiles();
        });

        var error = _m.Error ?? "";
        var errorChanged = ErrorText.Text != error;
        ErrorText.Text = error;
        ErrorText.Visibility = string.IsNullOrEmpty(_m.Error) ? Visibility.Collapsed : Visibility.Visible;
        if (errorChanged && error.Length > 0 && AutomationPeer.ListenerExists(AutomationEvents.LiveRegionChanged))
            UIElementAutomationPeer.CreatePeerForElement(ErrorText)?.RaiseAutomationEvent(AutomationEvents.LiveRegionChanged);
    }

    void SyncProfiles()
    {
        // Elle ayarlanmış parametrelerde hiçbir satır seçili görünmez.
        var matched = false;
        WithSync(() =>
        {
            foreach (var (p, row) in _rows)
            {
                var isMatch = p.Args == _m.Profile.Args;
                row.IsChecked = isMatch;
                if (isMatch) matched = true;
            }
        });

        if (!matched && !string.IsNullOrWhiteSpace(_m.Profile.Args))
        {
            var text = $"Özel profil: {_m.Profile.Args}";
            CustomProfileText.Text = text;
            CustomProfileText.ToolTip = text;
            CustomProfileText.Visibility = Visibility.Visible;
        }
        else
        {
            CustomProfileText.Visibility = Visibility.Collapsed;
        }
    }

    protected override void OnPreviewKeyDown(KeyEventArgs e)
    {
        // Meşgulken Space/Enter ile anahtar veya profil tetiklenmesini engeller.
        if (_m?.Busy == true && e.Key is Key.Space or Key.Enter)
            e.Handled = true;
        base.OnPreviewKeyDown(e);
    }

    void OnMainToggle(object sender, RoutedEventArgs e)
    {
        if (_syncing || _m is null) return;
        if (_m.Busy)
        {
            WithSync(() => MainSwitch.IsChecked = _m.Active);
            return;
        }
        _m.SetActive(MainSwitch.IsChecked == true);
    }

    void OnAutoToggle(object sender, RoutedEventArgs e)
    {
        if (_syncing || _m is null) return;
        if (_m.Busy)
        {
            WithSync(() => AutoSwitch.IsChecked = _m.AutoStart);
            return;
        }
        _m.SetAutoStart(AutoSwitch.IsChecked == true);
    }

    void OnAutoLabelClick(object sender, MouseButtonEventArgs e)
    {
        if (_m is null || _m.Busy) return;
        AutoSwitch.IsChecked = AutoSwitch.IsChecked != true;
    }
}
