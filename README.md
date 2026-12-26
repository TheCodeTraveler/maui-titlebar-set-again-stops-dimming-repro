# .NET MAUI: a `TitleBar` that was removed and set again no longer dims in an inactive window

Reported as [dotnet/maui#42506](https://github.com/dotnet/maui/issues/42506).

```csharp
var titleBar = new TitleBar { Title = "TITLEBAR" };
window.TitleBar = titleBar;
window.TitleBar = null;
window.TitleBar = titleBar;
```

The same `TitleBar` instance stops following the window: on Windows its title stays black when another window is active, and a later change of `FlowDirection` no longer moves its margin. A new `TitleBar` works.

## Run it

On Windows:

```sh
dotnet run -f net11.0-windows10.0.19041.0
```

The app removes its title bar and sets it again after 2 seconds. Then click another window.

On a Mac, for the `FlowDirection` case:

```sh
dotnet build -f net11.0-maccatalyst && open --env REPRO_CASE=set-again-rtl bin/Debug/net11.0-maccatalyst/maccatalyst-arm64/Repro.app
```

## Results (.NET MAUI 11.0.20)

CI takes a picture of the window while it is active and while another process's window is active, and reads the title's darkest pixel (0 is black).

| Windows | Active | Inactive | With `RightToLeft` set afterwards |
| --- | --- | --- | --- |
| Control: bar never removed | 0 | 77 (dimmed) | Title left of the window buttons |
| **Bug: same bar set again** | 0 | **0 (not dimmed)** | **Title under the window buttons** |
| Workaround: new `TitleBar` | 0 | 77 (dimmed) | Title left of the window buttons |

| Mac Catalyst, after setting `RightToLeft` | Title's distance from the right edge |
| --- | --- |
| Control: bar never removed | 16 pt |
| **Bug: same bar set again** | **106 pt** (the margin for the window buttons stays on the old side) |
| Workaround: new `TitleBar` | 16 pt |

On Mac Catalyst no title bar dims in these runs, not even the control: switching to another app raises no `Window.Deactivated` (known: [dotnet/maui#30093](https://github.com/dotnet/maui/issues/30093)).

- [CI run on 11.0.20](https://github.com/TheCodeTraveler/maui-titlebar-set-again-stops-dimming-repro/actions/runs/51913093217) (Windows Server 2025 and Mac Catalyst on macOS 27.0.1)
- [CI run on .NET MAUI `main`](https://github.com/TheCodeTraveler/maui-titlebar-set-again-stops-dimming-repro/actions/runs/51913098233) (`12.0.0-ci.main.26625.7`, commit `562b128`, Windows): same results

Versions: .NET SDK 11.0.100, workload set 11.0.100.1, Microsoft.Maui.Controls 11.0.20, Xcode 27.2.
