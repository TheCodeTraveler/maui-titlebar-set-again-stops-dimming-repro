namespace Repro;

public static class MauiProgram
{
	public static MauiApp CreateMauiApp() => MauiApp.CreateBuilder().UseMauiApp<App>().Build();
}

public class App : Application
{
	const string titleText = "TITLEBAR";

	// CI picks the case; a plain run shows the bug
	static readonly string reproCase = Environment.GetEnvironmentVariable("REPRO_CASE") ?? "set-again";

	protected override Window CreateWindow(IActivationState? activationState)
	{
		var page = new ContentPage { Content = new Label { Text = reproCase, Margin = 20 } };
		var window = new Window(page) { TitleBar = CreateTitleBar(), Width = 700, Height = 400 };

		window.Deactivated += async (_, _) =>
		{
			await Task.Delay(TimeSpan.FromSeconds(1));
			ReproLog.Write($"case={reproCase} DEACTIVATED title opacity {ReadTitleOpacity(window)}");
		};

		page.Loaded += async (_, _) =>
		{
			await Task.Delay(TimeSpan.FromSeconds(2));
			await ChangeTitleBar(window);
			await Task.Delay(TimeSpan.FromSeconds(1));
			ReproLog.Write($"case={reproCase} READY title opacity {ReadTitleOpacity(window)}");
			LogTitleFrame(window);
		};

		return window;
	}

	// Black on white, so the title's darkest pixel on screen shows how much it is dimmed
	static TitleBar CreateTitleBar() => new() { Title = titleText, BackgroundColor = Colors.White, ForegroundColor = Colors.Black };

	static async Task ChangeTitleBar(Window window)
	{
		if (window.TitleBar is not TitleBar titleBar)
		{
			return;
		}

		var (change, isRightToLeft) = reproCase.EndsWith("-rtl", StringComparison.Ordinal)
			? (reproCase[..^4], true)
			: (reproCase, false);

		if (change is not "kept")
		{
			window.TitleBar = null;
			await Task.Delay(TimeSpan.FromSeconds(1));
			titleBar = change is "new-bar" ? CreateTitleBar() : titleBar;
			window.TitleBar = titleBar;
			await Task.Delay(TimeSpan.FromSeconds(1));
		}

		if (isRightToLeft)
		{
			titleBar.FlowDirection = FlowDirection.RightToLeft;
		}
	}

	static Label? FindTitle(Window window) =>
		(window.TitleBar as IVisualTreeElement)?.GetVisualTreeDescendants().OfType<Label>().FirstOrDefault(label => label.Text is titleText);

	static string ReadTitleOpacity(Window window) =>
		FindTitle(window)?.Opacity.ToString(System.Globalization.CultureInfo.InvariantCulture) ?? "unknown";

	// Tells CI where to look in its picture of a Mac window; on Windows it asks UI Automation instead
	static void LogTitleFrame(Window window)
	{
#if MACCATALYST
		if (FindTitle(window)?.Handler?.PlatformView is UIKit.UIView { Window: UIKit.UIWindow platformWindow } title)
		{
			var frame = title.ConvertRectToView(title.Bounds, platformWindow);
			ReproLog.Write(FormattableString.Invariant(
				$"case={reproCase} TITLE x={frame.X:F0} y={frame.Y:F0} width={frame.Width:F0} height={frame.Height:F0} window={platformWindow.Bounds.Width:F0}"));
		}
#endif
	}
}

public static class ReproLog
{
	public static void Write(string message)
	{
		var line = $"TITLEBARREPRO {message}";
		Console.WriteLine(line);
		// A Windows app has no console, so CI reads a file
		if (Environment.GetEnvironmentVariable("REPRO_LOG") is string path)
		{
			File.AppendAllText(path, line + Environment.NewLine);
		}
	}
}
