// GoodbyeDPI tray kontrolü: sağ alttaki simge -> Aç/Kapat, "Windows açılınca otomatik aç", ayarı yeniden bul, Çıkış.
// GoodbyeDPI, install.ps1 ile elle başlatılan bir Windows servisi olarak kurulu; bu uygulama yönetici
// yetkisi olmadan sadece o servisi başlatıp durdurur. Derleme install.ps1 içinde (csc.exe, .NET Framework 4.x, C# 5).
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Reflection;
using System.ServiceProcess;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

static class Program
{
    const string RegKey = @"HKEY_CURRENT_USER\Software\GoodbyeDPITray";
    static readonly ServiceController Svc = new ServiceController("GoodbyeDPI");
    static readonly Icon OnIcon = MakeIcon(Color.FromArgb(35, 165, 90));
    static readonly Icon OffIcon = MakeIcon(Color.FromArgb(128, 128, 128));
    static NotifyIcon tray;
    static ToolStripMenuItem status, toggle, autoStart;

    [STAThread]
    static void Main()
    {
        bool firstInstance;
        using (new Mutex(true, "GoodbyeDPITray", out firstInstance))
        {
            if (!firstInstance) return;
            Application.EnableVisualStyles();

            status = new ToolStripMenuItem { Enabled = false };
            toggle = new ToolStripMenuItem("", null, delegate { if (IsOn()) Stop(); else Start(); });
            autoStart = new ToolStripMenuItem("Windows açılınca otomatik aç", null, delegate
            {
                autoStart.Checked = !autoStart.Checked;
                Registry.SetValue(RegKey, "AutoStart", autoStart.Checked ? 1 : 0);
            });
            autoStart.Checked = (Registry.GetValue(RegKey, "AutoStart", 0) as int?) == 1;

            var menu = new ContextMenuStrip();
            menu.Items.AddRange(new ToolStripItem[] {
                status, toggle, autoStart, new ToolStripSeparator(),
                new ToolStripMenuItem("Discord açılmıyorsa: ayarı yeniden bul", null, delegate { FindMode(); }),
                new ToolStripSeparator(),
                new ToolStripMenuItem("Çıkış (GoodbyeDPI'ı da kapatır)", null, delegate
                {
                    if (IsOn()) Stop();
                    tray.Visible = false;
                    Application.Exit();
                })
            });
            menu.Opening += delegate { UpdateUi(); };

            tray = new NotifyIcon { ContextMenuStrip = menu };
            // Sol tık da menüyü açsın (WinForms bunu kendiliğinden sadece sağ tıkta yapar).
            tray.MouseUp += (s, e) =>
            {
                if (e.Button == MouseButtons.Left)
                    typeof(NotifyIcon).GetMethod("ShowContextMenu", BindingFlags.Instance | BindingFlags.NonPublic).Invoke(tray, null);
            };
            UpdateUi();
            tray.Visible = true;

            if (autoStart.Checked && !IsOn()) Start();

            var timer = new System.Windows.Forms.Timer { Interval = 3000 }; // servis dışarıdan durursa simge güncellensin
            timer.Tick += delegate { UpdateUi(); };
            timer.Start();
            Application.Run();
        }
    }

    static bool IsOn()
    {
        try { Svc.Refresh(); return Svc.Status == ServiceControllerStatus.Running; }
        catch (InvalidOperationException) { return false; } // servis kurulu değil
    }

    static void Start()
    {
        try
        {
            Svc.Start();
            Svc.WaitForStatus(ServiceControllerStatus.Running, TimeSpan.FromSeconds(5));
            // goodbyedpi "çalışıyor"u hemen bildirir; WinDivert açılamazsa ardından kendini kapatır.
            Thread.Sleep(1500);
            if (!IsOn()) throw new Exception("Servis başlayıp hemen durdu. Olay Görüntüleyicisi > Windows Günlükleri > Sistem'e bak.");
        }
        catch (Exception ex) { ShowError("GoodbyeDPI açılamadı", ex); }
        UpdateUi();
    }

    static void Stop()
    {
        try
        {
            Svc.Stop();
            Svc.WaitForStatus(ServiceControllerStatus.Stopped, TimeSpan.FromSeconds(10));
        }
        catch (Exception ex) { ShowError("GoodbyeDPI kapatılamadı", ex); }
        UpdateUi();
    }

    // find-mode.ps1 modları dener ve çalışanı servise yazar; servis ayarı yönetici ister, o yüzden UAC sorulur.
    static void FindMode()
    {
        string script = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "find-mode.ps1");
        // Tam yol: kısa ad, çalışma klasörüne konmuş sahte bir powershell.exe'yi yönetici olarak çalıştırabilirdi.
        string ps = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
        try
        {
            Process.Start(new ProcessStartInfo(ps,
                "-NoProfile -ExecutionPolicy Bypass -File \"" + script + "\" -Pause") { Verb = "runas" });
        }
        catch (Win32Exception) { } // UAC'de "Hayır" dendi
    }

    static void ShowError(string title, Exception ex)
    {
        string msg = ex.Message + (ex.InnerException != null ? " " + ex.InnerException.Message : "");
        tray.ShowBalloonTip(8000, title, msg, ToolTipIcon.Error);
    }

    static void UpdateUi()
    {
        bool on = IsOn();
        tray.Icon = on ? OnIcon : OffIcon;
        tray.Text = on ? "GoodbyeDPI: AÇIK" : "GoodbyeDPI: KAPALI";
        status.Text = tray.Text;
        toggle.Text = on ? "Kapat" : "Aç";
    }

    static Icon MakeIcon(Color color)
    {
        using (var bmp = new Bitmap(32, 32))
        {
            using (var g = Graphics.FromImage(bmp))
            using (var fill = new SolidBrush(color))
            using (var font = new Font("Segoe UI", 20, FontStyle.Bold, GraphicsUnit.Pixel))
            using (var center = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                g.FillEllipse(fill, 0, 0, 31, 31);
                g.DrawString("D", font, Brushes.White, new RectangleF(0, 1, 32, 32), center);
            }
            return Icon.FromHandle(bmp.GetHicon());
        }
    }
}
