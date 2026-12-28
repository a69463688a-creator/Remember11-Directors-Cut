// Run the packaged entry point from an isolated test extraction. No debugging port.
using System;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using Microsoft.Web.WebView2.WinForms;

internal static class WindowsSmoke
{
    private static string mode;
    private static string report;
    private static bool busy;
    private static readonly Timer poll = new Timer { Interval = 180 };
    private static readonly DateTime deadline = DateTime.UtcNow.AddSeconds(22);
    private const string Check = @"(() => {
        const root = document.querySelector('.r11');
        if (!root) return 'loading';
        const text = root.innerText;
        const saved = localStorage.getItem('remember11:standalone:v1');
        const day = root.querySelector('.r11-calendar [aria-pressed=true]');
        if (MODE === 'resume') {
            const data = JSON.parse(saved || '{}');
            return day && day.innerText === '12' && root.querySelectorAll('.r11-calendar button').length === 2
                && data.diary && data.diary['first:0'] === 'test note'
                ? 'resume' : 'progress missing';
        }
        if (localStorage.length || saved || root.querySelector('.r11-calendar, nav, textarea, a')
            || root.querySelector('.r11-heading h3').innerText !== '1 月 11 日'
            || /1 月 1[2-7] 日/.test(root.innerHTML)
            || /心篇|悟篇|最终推理|故事梳理|TIPS|已记录/.test(text)) return 'not clean';
        if (MODE === 'write') {
            root.querySelector('.r11-diary button').click();
            setTimeout(() => {
                const box = root.querySelector('.r11-diary textarea');
                box.value = 'test note';
                box.dispatchEvent(new Event('input', {bubbles:true}));
                root.querySelector('.r11-turn .r11-solid').click();
            },0);
        }
        return 'clean';
    })()";

    private static async void Inspect(object sender, EventArgs e)
    {
        if (DateTime.UtcNow > deadline) { File.WriteAllText(report, "Timeout"); Environment.Exit(2); }
        if (busy || Application.OpenForms.Count == 0) return;
        busy = true;
        try
        {
            Form window = Application.OpenForms[0];
            WebView2 view = window.Controls[0] as WebView2;
            if (view == null || view.CoreWebView2 == null) return;
            string value = await view.CoreWebView2.ExecuteScriptAsync(Check.Replace("MODE", "'" + mode + "'"));
            if (value == "null" || value == "\"loading\"") return;
            if (mode == "write" && value == "\"clean\"") {
                await System.Threading.Tasks.Task.Delay(700);
                value = await view.CoreWebView2.ExecuteScriptAsync(
                    "localStorage.getItem('remember11:standalone:v1').includes('test note') ? 'write' : 'failed'");
            }
            File.WriteAllText(report, value);
            poll.Stop();
            window.Close();
        }
        catch (Exception ex) { File.WriteAllText(report, ex.Message); Environment.Exit(3); }
        finally { busy = false; }
    }

    [STAThread]
    static void Main(string[] args)
    {
        mode = args[0];
        report = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "smoke-result.txt");
        poll.Tick += Inspect;
        Application.Idle += delegate {
            if (!poll.Enabled && !busy) poll.Start();
        };
        try {
            Assembly app = Assembly.LoadFrom(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Remember11.exe"));
            app.EntryPoint.Invoke(null, null);
        }
        catch (Exception ex) { File.WriteAllText(report, ex.ToString()); Environment.Exit(4); }
    }
}
