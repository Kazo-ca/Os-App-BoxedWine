using Kazo.Os.Ecosystem;
using Microsoft.AspNetCore.Components.WebAssembly.Hosting;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.JSInterop;
using BoxedWine.Os;
using OsX86.Vm;

// The development host of BoxedWine (question 327 A), after the one of Os-x86: Kazo OS with the
// Os-x86 Feature and BoxedWine. The whole OS comes from Kazo.Os.Ecosystem.Host; the apps are the
// projects and packages referenced by the project, aggregated into this assembly by the build.
var builder = WebAssemblyHostBuilder.CreateDefault(args);
builder.AddKazoOsBrowserHost(HostAppCatalog.Load(typeof(Program).Assembly));
// ADR 0182 of Kazo: apps installed from packages (kazopkg) join the catalog before the OS starts.
WebAssemblyHost host = builder.Build();
// The host installs the environment of Os-x86 before the Feature's service does (it keeps one that
// is already there): the v86 engine, the image store of the OPFS, and the packs of Os-x86 built
// locally as the origin of the images (DevImages); the installed Feature has no image origin yet.
var baseAddress = new Uri(builder.HostEnvironment.BaseAddress);
// The VMs leave their private network through the test relay of Os-x86, which answers
// 203.0.113.9:80 in memory and reaches nothing else (no real Internet).
VmHost.Configure(VmHost.ForBrowser(host.Services.GetRequiredService<IJSRuntime>(), await DevImages.LoadCatalogAsync(baseAddress, CancellationToken.None)) with
{
    Relay = new OsX86.Network.LocalTestRelay().WithHttp("203.0.113.9", 80),
});
await host.LoadInstalledAppsAsync();
await host.RunAsync();
