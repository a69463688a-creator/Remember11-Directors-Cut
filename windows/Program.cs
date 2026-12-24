using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

[assembly: AssemblyTitle("Remember11 · 导演剪辑版攻略")]
[assembly: AssemblyProduct("Remember11 Director's Cut Guide")]
[assembly: AssemblyDescription("非官方离线攻略")]
[assembly: AssemblyVersion("1.0.1.0")]
[assembly: AssemblyFileVersion("1.0.1.0")]

internal static class GuideApp
{
    internal const string Title = "Remember11  /  攻略 · 导演剪辑版";
    internal static readonly string Root = AppDomain.CurrentDomain.BaseDirectory;
    internal static readonly string Web = Path.Combine(Root, "web");
    internal static readonly string Page = Path.Combine(Web, "Remember11.html");

    // The identifier belongs to one extracted copy. No progress or notes go in the package.
    internal static string CopyId()
    {
        string file = Path.Combine(Root, "lib", "copy.id");
        try
        {
            Guid id;
            if (File.Exists(file) && Guid.TryParseExact(File.ReadAllText(file), "N", out id))
                return id.ToString("N");
            string value = Guid.NewGuid().ToString("N");
            using (FileStream f = new FileStream(file, FileMode.CreateNew, FileAccess.Write, FileShare.None))
            using (StreamWriter w = new StreamWriter(f, Encoding.ASCII))
                w.Write(value);
            return value;
        }
        catch (UnauthorizedAccessException) { }
        catch (IOException) { }
        // Read-only media can still use a stable per-path profile.
        using (SHA256 hash = SHA256.Create())
            return BitConverter.ToString(hash.ComputeHash(Encoding.UTF8.GetBytes(Root.ToUpperInvariant()))).Replace("-", "");
    }

    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        if (!File.Exists(Page) || !File.Exists(Path.Combine(Root, "lib", "Microsoft.Web.WebView2.Core.dll")) ||
            !File.Exists(Path.Combine(Root, "lib", "Microsoft.Web.WebView2.WinForms.dll")))
        {
            MessageBox.Show("请先把压缩包完整解压到一个新文件夹，再从该文件夹启动 Remember11.exe。", Title);
            return;
        }
        string id = CopyId();
        bool first;
        using (Mutex mutex = new Mutex(true, @"Local\Remember11DC-" + id, out first))
        {
            if (!first)
            {
                MessageBox.Show("这份攻略已经打开。请切换到原窗口继续阅读。", Title);
                return;
            }
            string profile = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Remember11DirectorsCut", "Profiles", id);
            Application.Run(new GuideWindow(profile));
        }
    }
}

internal sealed class GuideWindow : Form
{
    private const string Host = "remember11.invalid";
    private const string Address = "https://" + Host + "/Remember11.html";
    private readonly string profile;
    private readonly WebView2 viewer = new WebView2();
    private bool failed;

    internal GuideWindow(string dataFolder)
    {
        profile = dataFolder;
        Text = GuideApp.Title;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        StartPosition = FormStartPosition.CenterScreen;
        Rectangle work = Screen.PrimaryScreen.WorkingArea;
        Size = new Size(Math.Min(work.Width - 24, 940), Math.Min(work.Height - 24, 960));
        MinimumSize = new Size(350, 440);
        BackColor = Color.FromArgb(16, 40, 64);
        viewer.Dock = DockStyle.Fill;
        viewer.DefaultBackgroundColor = BackColor;
        Controls.Add(viewer);
    }

    protected override async void OnShown(EventArgs e)
    {
        base.OnShown(e);
        try
        {
            CoreWebView2Environment.SetLoaderDllFolderPath(Path.Combine(GuideApp.Root, "lib"));
            CoreWebView2Environment env = await CoreWebView2Environment.CreateAsync(null, profile, null);
            if (IsDisposed) return;
            await viewer.EnsureCoreWebView2Async(env);
            if (IsDisposed) return;
            CoreWebView2 web = viewer.CoreWebView2;
            web.Settings.AreHostObjectsAllowed = false;
            web.Settings.IsWebMessageEnabled = false;
            web.Settings.IsStatusBarEnabled = false;
            web.Settings.AreDevToolsEnabled = false;
            web.Settings.AreDefaultContextMenusEnabled = false;
            web.SetVirtualHostNameToFolderMapping(Host, GuideApp.Web, CoreWebView2HostResourceAccessKind.Deny);
            web.NavigationStarting += delegate(object sender, CoreWebView2NavigationStartingEventArgs args) {
                args.Cancel = args.Uri != Address;
            };
            web.NewWindowRequested += delegate(object sender, CoreWebView2NewWindowRequestedEventArgs args) {
                args.Handled = true;
                Uri link;
                if (args.IsUserInitiated && Uri.TryCreate(args.Uri, UriKind.Absolute, out link)
                    && link.Scheme == Uri.UriSchemeHttps)
                {
                    try { Process.Start(new ProcessStartInfo(link.AbsoluteUri) { UseShellExecute = true }); }
                    catch (Exception) { MessageBox.Show(this, "无法打开外部链接，请检查默认浏览器。", GuideApp.Title); }
                }
            };
            web.NavigationCompleted += delegate(object sender, CoreWebView2NavigationCompletedEventArgs args) {
                if (!args.IsSuccess && args.WebErrorStatus != CoreWebView2WebErrorStatus.OperationCanceled) Fallback();
            };
            web.Navigate(Address);
        }
        catch (Exception) { Fallback(); }
    }

    private void Fallback()
    {
        if (IsDisposed || failed) return;
        failed = true;
        DialogResult result = MessageBox.Show(this,
            "未能启动 WebView2。请确认已完整解压并安装 Microsoft Edge WebView2 运行时。\n\n要用默认浏览器打开离线网页版吗？网页版的进度与程序分开保存。",
            GuideApp.Title, MessageBoxButtons.YesNo, MessageBoxIcon.Information);
        if (result == DialogResult.Yes)
        {
            try { Process.Start(new ProcessStartInfo(GuideApp.Page) { UseShellExecute = true }); }
            catch (Exception) { MessageBox.Show(this, @"请手动打开 web\Remember11.html。", GuideApp.Title); }
        }
        Close();
    }
}
