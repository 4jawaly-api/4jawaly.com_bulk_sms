# ASP.NET Core MVC

Keep the sibling `VB` folder with this project. It contains the shared HTTP client in `SmsApi.cs`. With the .NET 6 SDK and a local HTTPS development certificate, run `dotnet restore` and `dotnet run` here. Open the HTTPS URL in the output.

Connect with your API credentials, choose an active sender, and open the send form. Submitting that form makes a real paid request. Credentials stay in the in-memory session for up to 15 idle minutes. This local demo has no application login. Keep it off public networks.
