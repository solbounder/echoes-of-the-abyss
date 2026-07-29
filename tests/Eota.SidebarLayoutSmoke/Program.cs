using System.Reflection;
using System.Runtime.Loader;

if (args.Length != 1)
    throw new ArgumentException("Pass the compiled RogueEssence.dll path.");

string assemblyPath = Path.GetFullPath(args[0]);
string assemblyDirectory = Path.GetDirectoryName(assemblyPath)!;
AssemblyLoadContext.Default.Resolving += (_, name) =>
{
    string dependency = Path.Combine(assemblyDirectory, name.Name + ".dll");
    return File.Exists(dependency) ? AssemblyLoadContext.Default.LoadFromAssemblyPath(dependency) : null;
};

Assembly assembly = AssemblyLoadContext.Default.LoadFromAssemblyPath(assemblyPath);
Type layoutType = assembly.GetType("RogueEssence.SidebarLayout", true)!;
Type modeType = assembly.GetType("RogueEssence.SidebarMode", true)!;
Type positionType = assembly.GetType("RogueEssence.SidebarPosition", true)!;
MethodInfo calculate = layoutType.GetMethod("Calculate", BindingFlags.Public | BindingFlags.Static)!;

object Invoke(int backWidth, string mode, string position) => calculate.Invoke(null, new object[]
{
    backWidth, 720, 960, 720, 3, Enum.Parse(modeType, mode), Enum.Parse(positionType, position)
})!;

T Field<T>(object value, string name) => (T)value.GetType().GetField(name)!.GetValue(value)!;
int NestedInt(object value, string region, string field) => Field<int>(Field<object>(value, region), field);

object left = Invoke(1281, "Move", "Left");
object right = Invoke(1281, "Move", "Right");
object fallback = Invoke(1281, "Move", "Split");
object split = Invoke(1536, "Move", "Split");
object off = Invoke(1281, "Off", "Left");

if (!Field<bool>(left, "IsUsable") || NestedInt(left, "Game", "X") != 321 ||
    !Field<bool>(right, "IsUsable") || NestedInt(right, "Game", "X") != 0 ||
    !Field<bool>(fallback, "UsedSplitFallback") || NestedInt(fallback, "Game", "X") != 321 ||
    !Field<bool>(split, "IsUsable") || NestedInt(split, "Left", "Width") != 288 ||
    NestedInt(split, "Right", "Width") != 288 || Field<bool>(off, "IsUsable") ||
    NestedInt(off, "Game", "X") != 160)
    throw new InvalidOperationException("Compiled SidebarLayout.Calculate failed the layout matrix.");

Type regionPlanType = assembly.GetType("RogueEssence.SidebarRegionPlan", true)!;
MethodInfo calculateRegion = regionPlanType.GetMethod("Calculate", BindingFlags.NonPublic | BindingFlags.Static)!;
object Region(string position, bool leftSide) => calculateRegion.Invoke(null, new object[]
{
    Enum.Parse(positionType, position), leftSide, 4
})!;

object leftContent = Region("Left", true);
object rightContent = Region("Right", false);
object splitLeftContent = Region("Split", true);
object splitRightContent = Region("Split", false);
if (Field<int>(leftContent, "TeamStart") != 0 || Field<int>(leftContent, "TeamEnd") != 4 ||
    !Field<bool>(leftContent, "DrawObjective") || !Field<bool>(leftContent, "DrawMap") ||
    Field<int>(rightContent, "TeamStart") != 0 || Field<int>(rightContent, "TeamEnd") != 4 ||
    !Field<bool>(rightContent, "DrawObjective") || !Field<bool>(rightContent, "DrawMap") ||
    Field<int>(splitLeftContent, "TeamStart") != 0 || Field<int>(splitLeftContent, "TeamEnd") != 2 ||
    Field<bool>(splitLeftContent, "DrawObjective") || !Field<bool>(splitLeftContent, "DrawMap") ||
    Field<int>(splitRightContent, "TeamStart") != 2 || Field<int>(splitRightContent, "TeamEnd") != 4 ||
    !Field<bool>(splitRightContent, "DrawObjective") || Field<bool>(splitRightContent, "DrawMap"))
    throw new InvalidOperationException("Compiled SidebarRegionPlan failed the content matrix.");

bool Calls(MethodInfo caller, MethodInfo target)
{
    byte[] il = caller.GetMethodBody()?.GetILAsByteArray() ?? Array.Empty<byte>();
    byte[] token = BitConverter.GetBytes(target.MetadataToken);
    for (int ii = 1; ii <= il.Length - token.Length; ii++)
    {
        if (il[ii - 1] != 0x28 && il[ii - 1] != 0x6F)
            continue;
        if (il.AsSpan(ii, token.Length).SequenceEqual(token))
            return true;
    }
    return false;
}

Type sidebarSettingsMenuType = assembly.GetType("RogueEssence.Menu.SidebarSettingsMenu", true)!;
Type baseSettingsMenuType = assembly.GetType("RogueEssence.Menu.BaseSettingsMenu", true)!;
Type singleStripMenuType = assembly.GetType("RogueEssence.Menu.SingleStripMenu", true)!;
Type sidebarSettingsType = assembly.GetType("RogueEssence.SidebarSettings", true)!;
Type sidebarManagerType = assembly.GetType("RogueEssence.SidebarManager", true)!;
Type menuManagerType = assembly.GetType("RogueEssence.Menu.MenuManager", true)!;

MethodInfo confirmSettings = sidebarSettingsMenuType.GetMethod("ConfirmSettings", BindingFlags.NonPublic | BindingFlags.Instance)!;
MethodInfo canceled = sidebarSettingsMenuType.GetMethod("Canceled", BindingFlags.NonPublic | BindingFlags.Instance)!;
MethodInfo removeMenu = menuManagerType.GetMethod("RemoveMenu", BindingFlags.Public | BindingFlags.Instance, null, Type.EmptyTypes, null)!;
MethodInfo saveSettings = sidebarManagerType.GetMethod("SaveSettings", BindingFlags.Public | BindingFlags.Static)!;
MethodInfo applyWindowSettings = sidebarManagerType.GetMethod("ApplyWindowSettings", BindingFlags.Public | BindingFlags.Static)!;

if (!baseSettingsMenuType.IsAssignableFrom(sidebarSettingsMenuType) ||
    canceled.DeclaringType != singleStripMenuType || !Calls(canceled, removeMenu) ||
    !Calls(confirmSettings, sidebarSettingsType.GetProperty("Mode")!.SetMethod!) ||
    !Calls(confirmSettings, sidebarSettingsType.GetProperty("Position")!.SetMethod!) ||
    !Calls(confirmSettings, sidebarSettingsType.GetProperty("WindowFormat")!.SetMethod!) ||
    !Calls(confirmSettings, saveSettings) || !Calls(confirmSettings, applyWindowSettings))
    throw new InvalidOperationException("Compiled SidebarSettingsMenu failed save/cancel contract checks.");

Console.WriteLine("Compiled sidebar layout, content, and settings contracts passed.");
