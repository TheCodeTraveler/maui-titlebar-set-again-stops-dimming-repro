namespace Repro.WinUI;

public partial class App : MauiWinUIApplication
{
	public App()
	{
		UnhandledException += (_, e) => ReproLog.Write($"UNHANDLED {e.Exception}");
		InitializeComponent();
	}

	protected override MauiApp CreateMauiApp() => MauiProgram.CreateMauiApp();
}
