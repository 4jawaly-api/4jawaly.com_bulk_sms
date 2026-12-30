# Windows samples

Open the solution of your choice in Visual Studio with the .NET Framework 4.8 targeting pack. Restore NuGet packages before building. The projects use PackageReference for Newtonsoft.Json.

- `VB/SMSControl4Jawaly.sln` builds the original C# library with the SMS, balance and sender methods. Use the string overload for alphanumeric secrets.
- `C#/API_Example.sln` and `VB.NET/API_Example_VB.sln` provide the Windows Forms demos. Keep `VB` beside these folders because they share the HTTP client.
- `C#/example/send.cs` is a separate console example. It reads `JAWALY_APP_ID` and `JAWALY_APP_SECRET`, and requires an explicit `--send` flag.

Connect first and use approved sender names. Sending is a live operation. A job ID denotes acceptance. Use the provider report to confirm delivery.
