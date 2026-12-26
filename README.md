# .NET MAUI: a `TitleBar` that was removed and set again no longer dims in an inactive window

```csharp
var titleBar = new TitleBar { Title = "TITLEBAR" };
window.TitleBar = titleBar;
window.TitleBar = null;
window.TitleBar = titleBar;
```
