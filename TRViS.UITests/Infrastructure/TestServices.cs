namespace TRViS.UITests.Infrastructure;

/// <summary>
/// Backing services some fixtures depend on. Each check fails fast with the
/// service's own error, so a missing dependency doesn't surface later as a
/// confusing UI assertion.
/// </summary>
public static class TestServices
{
	static readonly HttpClient Http = new() { Timeout = TimeSpan.FromSeconds(15) };

	static string Env(string name, string fallback)
		=> Environment.GetEnvironmentVariable(name) is { Length: > 0 } v ? v : fallback;

	/// <summary>
	/// Staging timetable API that serves the train-number search fixtures
	/// (duty and train records the search seams resolve against).
	/// </summary>
	public static Uri TimetableApi => new(Env("TRVIS_TIMETABLE_API", "https://timetable-api.staging.trvis.test/"));

	/// <summary>
	/// TRViS.ReferenceServer (docker-compose.integration-tests.yml) used for
	/// WebSocket sync status checks.
	/// </summary>
	public static Uri ReferenceServer => new(Env("TRVIS_REFERENCE_SERVER", "http://localhost:8080/"));

	public static void EnsureTimetableApiAvailable() => EnsureHealthy(TimetableApi);

	public static void EnsureReferenceServerAvailable() => EnsureHealthy(ReferenceServer);

	static void EnsureHealthy(Uri baseUri)
	{
		using var response = Http.GetAsync(new Uri(baseUri, "health")).GetAwaiter().GetResult();
		response.EnsureSuccessStatusCode();
	}
}
