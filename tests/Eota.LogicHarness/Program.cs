using System.Text.Json;
using NLua;

if (args.Length != 2)
{
    Console.Error.WriteLine("Usage: Eota.LogicHarness <quest-script-root> <harness.lua>");
    return 2;
}

var scriptRoot = Path.GetFullPath(args[0]);
var harnessPath = Path.GetFullPath(args[1]);
if (!Directory.Exists(scriptRoot) || !File.Exists(harnessPath))
{
    Console.Error.WriteLine("The script root or Lua harness does not exist.");
    return 2;
}

try
{
    using var lua = new Lua();
    lua.LoadCLRPackage();
    lua["EOTA_SCRIPT_ROOT"] = scriptRoot.Replace('\\', '/');
    lua.DoString("package.path = EOTA_SCRIPT_ROOT .. '/?.lua;' .. package.path");
    foreach (var luaPath in Directory.EnumerateFiles(
        scriptRoot, "*.lua", SearchOption.AllDirectories).Order(StringComparer.Ordinal))
    {
        var relative = Path.GetRelativePath(scriptRoot, luaPath).Replace('\\', '/');
        using var compiled = lua.LoadString(File.ReadAllText(luaPath), "@" + relative);
    }
    lua.DoFile(harnessPath);

    var moduleResultJson = lua["EOTA_MODULE_HARNESS_RESULT_JSON"] as string
        ?? throw new InvalidOperationException("Lua module harness omitted its result JSON.");
    using var moduleResult = JsonDocument.Parse(moduleResultJson);
    if (!moduleResult.RootElement.GetProperty("passed").GetBoolean() ||
        moduleResult.RootElement.GetProperty("cases").GetInt32() < 1)
    {
        throw new InvalidOperationException("Lua module harness reported failure.");
    }
    Console.WriteLine("[EOTA] module_harness_result=" + moduleResultJson);
    return 0;
}
catch (Exception exception)
{
    Console.Error.WriteLine(exception);
    return 1;
}
