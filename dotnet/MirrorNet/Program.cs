using System.Diagnostics;
using System.Text.Json;

try
{
var to = GetArg("--to") ?? Environment.GetEnvironmentVariable("MIRROR_TO");
if (string.IsNullOrWhiteSpace(to))
{
    Console.Error.WriteLine("Uso: MirrorNet --to=gitlab|github [--repo=owner/name.git] [--source=origin]");
    return 2;
}

bool isGitlab = to.Equals("gitlab", StringComparison.OrdinalIgnoreCase);
string tokenName = isGitlab ? "GITLAB_TOKEN" : "GH_TOKEN";
string token = Environment.GetEnvironmentVariable(tokenName)
    ?? throw new InvalidOperationException($"Define {tokenName}");

string? defaultRepo = null;
string configPath = Path.Combine(AppContext.BaseDirectory, "mirror.json");
if (File.Exists(configPath))
{
    using var doc = JsonDocument.Parse(File.ReadAllText(configPath));
    string key = isGitlab ? "GitlabRepo" : "GithubRepo";
    if (doc.RootElement.TryGetProperty(key, out var value)) defaultRepo = value.GetString();
}

string repo = GetArg("--repo")
    ?? Environment.GetEnvironmentVariable(isGitlab ? "GITLAB_REPO" : "GITHUB_REPO")
    ?? defaultRepo
    ?? throw new InvalidOperationException("Define --repo o GITLAB_REPO/GITHUB_REPO");

string source = GetArg("--source") ?? Environment.GetEnvironmentVariable("MIRROR_SOURCE") ?? "origin";
string user = isGitlab ? "oauth2" : "x-access-token";
string host = isGitlab ? "gitlab.com" : "github.com";
string remote = isGitlab ? "gitlab-mirror" : "github-mirror";
string url = GetArg("--url") ?? Environment.GetEnvironmentVariable("MIRROR_URL")
    ?? $"https://{user}:{token}@{host}/{repo}";

RunGit(false, true, "remote", "remove", remote);
RunGit(false, false, "remote", "add", remote, url);

if (RunGit(true, false, "rev-parse", "--is-shallow-repository").Trim() == "true")
    RunGit(false, false, "fetch", "--unshallow", "--tags", source);
RunGit(false, false, "fetch", "--force", "--prune", "--tags", source);

string[] refs = RunGit(true, false, "for-each-ref", "--format=%(refname)", $"refs/remotes/{source}/")
    .Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
string prefix = $"refs/remotes/{source}/";
var specs = new List<string>();
foreach (string line in refs)
{
    if (line == $"{prefix}HEAD" || !line.StartsWith(prefix, StringComparison.Ordinal)) continue;
    string branch = line[prefix.Length..];
    specs.Add($"{line}:refs/heads/{branch}");
}
if (specs.Count == 0) throw new InvalidOperationException($"No se encontraron ramas en {source}");
specs.Add("refs/tags/*:refs/tags/*");

var pushArgs = new List<string> { "-c", "credential.helper=", "push", "--force", "--prune", remote };
pushArgs.AddRange(specs);
RunGit(false, false, pushArgs.ToArray());

Console.WriteLine($"[ok] espejo {(isGitlab ? "GitHub -> GitLab" : "GitLab -> GitHub")} actualizado (.NET)");
return 0;
}
catch (Exception ex)
{
    Console.Error.WriteLine($"[error] {ex.Message}");
    return 1;
}

string? GetArg(string name)
{
    foreach (string a in args)
        if (a.StartsWith(name + "=", StringComparison.Ordinal)) return a[(name.Length + 1)..];
    return null;
}

string RunGit(bool capture, bool allowFailure, params string[] args2)
{
    var psi = new ProcessStartInfo("git") { UseShellExecute = false };
    foreach (string a in args2) psi.ArgumentList.Add(a);
    if (capture) psi.RedirectStandardOutput = true;
    if (capture || allowFailure) psi.RedirectStandardError = true;
    using var p = Process.Start(psi) ?? throw new InvalidOperationException("No se pudo iniciar git");
    string stdout = capture ? p.StandardOutput.ReadToEnd() : string.Empty;
    string stderr = (capture || allowFailure) ? p.StandardError.ReadToEnd() : string.Empty;
    p.WaitForExit();
    if (p.ExitCode != 0 && !allowFailure)
        throw new InvalidOperationException($"git {string.Join(' ', args2)} fallo ({p.ExitCode}): {stderr}");
    return capture ? stdout : string.Empty;
}
