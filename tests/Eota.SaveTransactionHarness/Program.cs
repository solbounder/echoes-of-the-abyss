using System.Diagnostics;
using System.Reflection;
using RogueEssence.Data;

const int CrashExitCode = 86;

if (args.Length == 3 && args[0] == "--child")
{
    RunCrashChild(args[1], args[2]);
    return;
}

string root = Path.Combine(Path.GetTempPath(), "eota-save-transaction-" + Guid.NewGuid().ToString("N"));
Directory.CreateDirectory(root);

try
{
    RunCrashCase("during_prepare", root, expectCommitted: false, expectBackup: false);
    RunCrashCase("after_prepare", root, expectCommitted: false, expectBackup: false);
    RunCrashCase("after_archive", root, expectCommitted: true, expectBackup: true);
    RunCrashCase("after_commit", root, expectCommitted: true, expectBackup: true);
    TestRejectedPreparedSave(root);
    TestAtomicRotation(root);
    Console.WriteLine("PASS: 6 save-transaction crash/recovery cases");
}
finally
{
    if (Directory.Exists(root))
        Directory.Delete(root, true);
}

static void RunCrashCase(string stage, string root, bool expectCommitted, bool expectBackup)
{
    string caseRoot = Path.Combine(root, stage);
    Directory.CreateDirectory(caseRoot);
    File.WriteAllText(Path.Combine(caseRoot, "SAVE.rssv"), "old");
    File.WriteAllText(Path.Combine(caseRoot, "QUICKSAVE.rsqs"), "run");

    ProcessStartInfo start = new ProcessStartInfo
    {
        FileName = Environment.ProcessPath!,
        UseShellExecute = false
    };
    if (String.Equals(Path.GetFileNameWithoutExtension(Environment.ProcessPath), "dotnet",
        StringComparison.OrdinalIgnoreCase))
        start.ArgumentList.Add(Assembly.GetExecutingAssembly().Location);
    start.ArgumentList.Add("--child");
    start.ArgumentList.Add(stage);
    start.ArgumentList.Add(caseRoot);

    using Process child = Process.Start(start)!;
    child.WaitForExit();
    Assert(child.ExitCode == CrashExitCode, stage + " child did not stop at the injection point");

    string main = Path.Combine(caseRoot, "SAVE.rssv");
    string backup = Path.Combine(caseRoot, "SAVE.rssv.bak");
    string pending = Path.Combine(caseRoot, "SAVE.rssv.pending");
    string quicksave = Path.Combine(caseRoot, "QUICKSAVE.rsqs");
    PreparedSaveRecovery result = SaveTransaction.Recover(pending, main, backup, quicksave, IsNewSave);

    if (expectCommitted)
    {
        Assert(File.ReadAllText(main) == "new", stage + " did not recover the completed save");
        Assert(result is PreparedSaveRecovery.Committed or PreparedSaveRecovery.None,
            stage + " returned an unexpected recovery state");
    }
    else
    {
        Assert(File.ReadAllText(main) == "old", stage + " overwrote the checkpoint");
        Assert(File.Exists(quicksave), stage + " lost the resumable quicksave");
        Assert(!File.Exists(pending), stage + " left a stale pending save");
    }

    Assert(File.Exists(backup) == expectBackup, stage + " backup state was incorrect");
}

static void RunCrashChild(string stage, string caseRoot)
{
    string main = Path.Combine(caseRoot, "SAVE.rssv");
    string backup = Path.Combine(caseRoot, "SAVE.rssv.bak");
    string pending = Path.Combine(caseRoot, "SAVE.rssv.pending");
    string quicksave = Path.Combine(caseRoot, "QUICKSAVE.rsqs");

    if (stage == "during_prepare")
    {
        using FileStream stream = new FileStream(pending + ".tmp", FileMode.Create,
            FileAccess.Write, FileShare.None, 4096, FileOptions.WriteThrough);
        using StreamWriter writer = new StreamWriter(stream);
        writer.Write("partial");
        writer.Flush();
        stream.Flush(true);
        Environment.Exit(CrashExitCode);
    }

    SaveTransaction.Prepare(pending, stream =>
    {
        using StreamWriter writer = new StreamWriter(stream, leaveOpen: true);
        writer.Write("new");
        writer.Flush();
    });

    if (stage == "after_prepare")
        Environment.Exit(CrashExitCode);

    File.Delete(quicksave);
    if (stage == "after_archive")
        Environment.Exit(CrashExitCode);

    SaveTransaction.Commit(pending, main, backup);
    if (stage == "after_commit")
        Environment.Exit(CrashExitCode);

    throw new InvalidOperationException("Unknown crash stage: " + stage);
}

static void TestRejectedPreparedSave(string root)
{
    string caseRoot = Path.Combine(root, "rejected");
    Directory.CreateDirectory(caseRoot);
    string main = Path.Combine(caseRoot, "SAVE.rssv");
    string backup = Path.Combine(caseRoot, "SAVE.rssv.bak");
    string pending = Path.Combine(caseRoot, "SAVE.rssv.pending");
    string quicksave = Path.Combine(caseRoot, "QUICKSAVE.rsqs");
    File.WriteAllText(main, "old");
    File.WriteAllText(pending, "corrupt");

    PreparedSaveRecovery result = SaveTransaction.Recover(pending, main, backup, quicksave, IsNewSave);
    Assert(result == PreparedSaveRecovery.Rejected, "invalid pending save was not rejected");
    Assert(File.ReadAllText(main) == "old", "invalid pending save replaced the main save");
    Assert(File.Exists(pending + ".corrupt"), "invalid pending save was not quarantined");
}

static void TestAtomicRotation(string root)
{
    string caseRoot = Path.Combine(root, "atomic");
    Directory.CreateDirectory(caseRoot);
    string main = Path.Combine(caseRoot, "SAVE.rssv");
    string backup = Path.Combine(caseRoot, "SAVE.rssv.bak");
    string staging = Path.Combine(caseRoot, "SAVE.rssv.write");
    File.WriteAllText(main, "v1");

    SaveTransaction.AtomicWrite(main, backup, staging, stream => Write(stream, "v2"));
    Assert(File.ReadAllText(main) == "v2", "first atomic write failed");
    Assert(File.ReadAllText(backup) == "v1", "first backup was incorrect");

    SaveTransaction.AtomicWrite(main, backup, staging, stream => Write(stream, "v3"));
    Assert(File.ReadAllText(main) == "v3", "second atomic write failed");
    Assert(File.ReadAllText(backup) == "v2", "backup did not rotate");
}

static void Write(Stream stream, string value)
{
    using StreamWriter writer = new StreamWriter(stream, leaveOpen: true);
    writer.Write(value);
    writer.Flush();
}

static bool IsNewSave(string path) => File.ReadAllText(path) == "new";

static void Assert(bool condition, string message)
{
    if (!condition)
        throw new InvalidOperationException(message);
}
