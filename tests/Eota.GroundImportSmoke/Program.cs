using System.Security.Cryptography;
using System.Text.Json;
using System.Text.Json.Nodes;

const string ExpectedSourceHash =
    "100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140";

static void Expect(bool condition, string message)
{
    if (!condition)
        throw new InvalidOperationException(message);
}

static JsonObject ReadMap(string path)
{
    var root = ReadRoot(path);
    return root["Object"]?.AsObject()
        ?? throw new InvalidOperationException($"'{path}' has no serialized map object.");
}

static JsonObject ReadRoot(string path)
{
    using var stream = File.OpenRead(path);
    return JsonNode.Parse(stream)?.AsObject()
        ?? throw new InvalidOperationException($"'{path}' is not valid JSON.");
}

static void WriteRoot(JsonObject root, string path)
{
    var temporary = path + ".writing-" + Guid.NewGuid().ToString("N");
    try
    {
        using (var stream = File.Create(temporary))
        using (var writer = new Utf8JsonWriter(stream))
            root.WriteTo(writer);
        File.Move(temporary, path, true);
    }
    finally
    {
        if (File.Exists(temporary))
            File.Delete(temporary);
    }
}

static JsonObject Object(JsonNode? node, string description) =>
    node as JsonObject
        ?? throw new InvalidOperationException($"{description} must be an object.");

static JsonArray Array(JsonNode? node, string description) =>
    node as JsonArray
        ?? throw new InvalidOperationException($"{description} must be an array.");

static string String(JsonObject value, string property) =>
    value[property]?.GetValue<string>()
        ?? throw new InvalidOperationException($"Missing string property '{property}'.");

static int Int(JsonObject value, string property) =>
    value[property]?.GetValue<int>()
        ?? throw new InvalidOperationException($"Missing integer property '{property}'.");

static bool Bool(JsonObject value, string property) =>
    value[property]?.GetValue<bool>()
        ?? throw new InvalidOperationException($"Missing boolean property '{property}'.");

static int AssertPositiveFrameTimes(JsonNode? node, string path)
{
    var count = 0;
    switch (node)
    {
        case JsonObject obj:
            foreach (var property in obj)
            {
                var childPath = path + "." + property.Key;
                if (property.Key == "FrameTime" && property.Value is not null)
                {
                    var frameTime = property.Value.GetValue<int>();
                    Expect(frameTime >= 1,
                        $"Non-positive animation FrameTime {frameTime} at {childPath}.");
                    count++;
                }
                else
                {
                    count += AssertPositiveFrameTimes(property.Value, childPath);
                }
            }
            break;
        case JsonArray array:
            for (var index = 0; index < array.Count; index++)
                count += AssertPositiveFrameTimes(array[index], $"{path}[{index}]");
            break;
    }
    return count;
}

static (int X, int Y, int Width, int Height) Rect(JsonObject entity)
{
    var collider = Object(entity["Collider"], $"{String(entity, "EntName")} collider");
    return (Int(collider, "X"), Int(collider, "Y"),
        Int(collider, "Width"), Int(collider, "Height"));
}

static (int X, int Y) CharacterLoc(JsonObject character)
{
    var loc = Object(character["serializationLoc"],
        $"{String(character, "EntName")} serialization location");
    return (Int(loc, "X"), Int(loc, "Y"));
}

const int CollisionCellSize = 8;
const int ActorFootprintCells = 2;

static HashSet<(int X, int Y)> ReachableActorFootprints(
    JsonArray obstacles,
    IEnumerable<(int X, int Y, int Width, int Height)> objectBlockers,
    int startX,
    int startY)
{
    var width = obstacles.Count;
    var height = Array(obstacles[0], "obstacle column").Count;
    var blockedByObject = new bool[width, height];
    foreach (var blocker in objectBlockers)
    {
        var minX = Math.Max(0, blocker.X / CollisionCellSize);
        var minY = Math.Max(0, blocker.Y / CollisionCellSize);
        var maxX = Math.Min(width - 1,
            (blocker.X + blocker.Width - 1) / CollisionCellSize);
        var maxY = Math.Min(height - 1,
            (blocker.Y + blocker.Height - 1) / CollisionCellSize);
        for (var x = minX; x <= maxX; x++)
        for (var y = minY; y <= maxY; y++)
            blockedByObject[x, y] = true;
    }
    bool IsOpen(int x, int y)
    {
        if (x < 0 || y < 0 || x >= width || y >= height)
            return false;
        var column = Array(obstacles[x], "obstacle column");
        return Int(Object(column[y], "obstacle"), "Tags") == 0 &&
            !blockedByObject[x, y];
    }

    bool IsFootprintOpen(int x, int y)
    {
        for (var offsetX = 0; offsetX < ActorFootprintCells; offsetX++)
        for (var offsetY = 0; offsetY < ActorFootprintCells; offsetY++)
        {
            if (!IsOpen(x + offsetX, y + offsetY))
                return false;
        }
        return true;
    }

    Expect(IsFootprintOpen(startX, startY),
        "The entrance cannot contain an unobstructed 16x16 actor footprint.");
    var visited = new HashSet<(int X, int Y)> { (startX, startY) };
    var frontier = new Queue<(int X, int Y)>();
    frontier.Enqueue((startX, startY));
    (int X, int Y)[] directions = [(1, 0), (-1, 0), (0, 1), (0, -1)];
    while (frontier.TryDequeue(out var current))
    {
        foreach (var direction in directions)
        {
            var next = (current.X + direction.X, current.Y + direction.Y);
            if (IsFootprintOpen(next.Item1, next.Item2) && visited.Add(next))
                frontier.Enqueue(next);
        }
    }
    return visited;
}

static int CountReachableInteractionFootprints(
    (int X, int Y, int Width, int Height) rect,
    HashSet<(int X, int Y)> reachable)
{
    return CountReachableTouchApproaches(rect, reachable);
}

static int CountReachableTouchApproaches(
    (int X, int Y, int Width, int Height) rect,
    HashSet<(int X, int Y)> reachable)
{
    // The two canonical Origins exit colliders are four pixels thick while
    // this smoke test intentionally samples movement on PMDO's eight-pixel
    // collision grid.  A reachable anchor within the next sub-cell movement
    // step is therefore a real engine approach even though its sampled edge
    // is not exactly equal to the four-pixel collider edge.
    var count = 0;
    foreach (var anchor in reachable)
    {
        var actorLeft = anchor.X * CollisionCellSize;
        var actorTop = anchor.Y * CollisionCellSize;
        var actorRight = actorLeft + ActorFootprintCells * CollisionCellSize;
        var actorBottom = actorTop + ActorFootprintCells * CollisionCellSize;
        var objectRight = rect.X + rect.Width;
        var objectBottom = rect.Y + rect.Height;
        var verticalOverlap = actorTop < objectBottom && actorBottom > rect.Y;
        var horizontalOverlap = actorLeft < objectRight && actorRight > rect.X;
        var horizontalGap = Math.Min(Math.Abs(actorLeft - objectRight),
            Math.Abs(rect.X - actorRight));
        var verticalGap = Math.Min(Math.Abs(actorTop - objectBottom),
            Math.Abs(rect.Y - actorBottom));
        if ((verticalOverlap && horizontalGap < CollisionCellSize) ||
            (horizontalOverlap && verticalGap < CollisionCellSize))
            count++;
    }
    return count;
}

static int NormalizeFrameTimes(JsonNode? node)
{
    var count = 0;
    switch (node)
    {
        case JsonObject obj:
            foreach (var property in obj.ToArray())
            {
                if (property.Key == "FrameTime" && property.Value is not null &&
                    property.Value.GetValue<int>() < 1)
                {
                    obj[property.Key] = 1;
                    count++;
                }
                else
                {
                    count += NormalizeFrameTimes(property.Value);
                }
            }
            break;
        case JsonArray array:
            foreach (var child in array)
                count += NormalizeFrameTimes(child);
            break;
    }
    return count;
}

static int PrepareV10EditorMap(string inputPath, string outputPath)
{
    var root = ReadRoot(inputPath);
    var map = Object(root["Object"], "editor map");
    var layer = Object(Array(map["Entities"], "editor entity layers").Single(),
        "editor entity layer");
    var objects = Array(layer["GroundObjects"], "editor ground objects");
    var characters = Array(layer["MapChars"], "editor characters");
    var markers = Array(layer["Markers"], "editor markers");
    var changes = new List<string>();

    JsonObject? FindObject(string name) => objects
        .Select(node => Object(node, "editor ground object"))
        .SingleOrDefault(node => String(node, "EntName") == name);
    JsonObject? FindCharacter(string name) => characters
        .Select(node => Object(node, "editor character"))
        .SingleOrDefault(node => String(node, "EntName") == name);
    JsonObject? FindMarker(string name) => markers
        .Select(node => Object(node, "editor marker"))
        .SingleOrDefault(node => String(node, "EntName") == name);

    var combee = FindObject("Combee_Service");
    var combeeEditor = FindObject("Combee_Service_1");
    Expect(combee is null || combeeEditor is null,
        "Editor map contains both Combee service aliases.");
    if (combee is null)
    {
        combee = combeeEditor ?? throw new InvalidOperationException(
            "Editor map is missing the replacement Combee service object.");
        combee["EntName"] = "Combee_Service";
        changes.Add("renamed Combee_Service_1 to Combee_Service");
    }

    var house = FindObject("Team_House_Entrance");
    var assembly = FindObject("Assembly_Service");
    Expect(house is null || assembly is null,
        "Editor map contains both house entrance aliases.");
    if (house is null)
    {
        house = assembly ?? throw new InvalidOperationException(
            "Editor map is missing its authored team house.");
        house["EntName"] = "Team_House_Entrance";
        changes.Add("renamed Assembly_Service to Team_House_Entrance");
    }

    string[] actionObjects =
    [
        "Abyss_Gate", "Team_House_Entrance", "Post_Office", "Kecleon_Stall",
        "Recruitment_Focus", "Timburr_Site", "Bank_Service", "Storage_Service",
        "Training_Service", "Audino_Service", "Cafe_Service", "Bidoof_Service",
        "Noctowl_Service", "Klefki_Service", "Kirlia_Service",
        "Croagunk_Service", "Combee_Service", "Porygon2_Service",
        "Makuhita_Service"
    ];
    foreach (var name in actionObjects)
    {
        var obj = FindObject(name) ?? throw new InvalidOperationException(
            $"Editor map is missing required authored object '{name}'.");
        if (Int(obj, "triggerType") != 1)
            changes.Add($"set {name} trigger to Action");
        obj["triggerType"] = 1;
        obj["EntEnabled"] = true;
        obj["Passable"] = false;
    }

    string[] talkingCharacters =
    [
        "Chatot", "Visitor_Sentret", "Visitor_Rattata", "Visitor_Zigzagoon",
        "Builder_Machop", "Builder_Geodude", "Builder_Diglett", "Garden_Budew",
        "Garden_Bellossom", "Garden_Sunflora", "Resident_Marill",
        "Resident_Skitty", "Resident_Togetic"
    ];
    foreach (var name in talkingCharacters)
    {
        var character = FindCharacter(name) ?? throw new InvalidOperationException(
            $"Editor map is missing authored character '{name}'.");
        if (Int(character, "triggerType") != 1)
            changes.Add($"set {name} trigger to Action");
        character["triggerType"] = 1;
        character["EntEnabled"] = true;
    }

    var characterTemplate = FindCharacter("Kirlia") ?? throw new InvalidOperationException(
        "Editor map is missing the NPC template required for V10 story anchors.");
    foreach (var anchor in new[]
    {
        (Name: "Dusknoir", Species: "dusknoir", Gender: 1,
            X: 119, Y: 639, Direction: 5),
        (Name: "Celebi", Species: "celebi", Gender: 0,
            X: 368, Y: 281, Direction: 0)
    })
    {
        var character = FindCharacter(anchor.Name);
        var added = character is null;
        if (character is null)
        {
            character = Object(characterTemplate.DeepClone(), anchor.Name);
            character["EntName"] = anchor.Name;
            characters.Add(character);
            changes.Add($"added V10 story anchor {anchor.Name}");
        }
        character["triggerType"] = 1;
        character["EntEnabled"] = true;
        var form = Object(Object(character["Data"], anchor.Name + " data")["BaseForm"],
            anchor.Name + " base form");
        form["Species"] = anchor.Species;
        form["Gender"] = anchor.Gender;
        var location = Object(character["serializationLoc"],
            anchor.Name + " location");
        if (added)
        {
            location["X"] = anchor.X;
            location["Y"] = anchor.Y;
            character["serializationDir"] = anchor.Direction;
        }
        var collider = Object(character["Collider"], anchor.Name + " collider");
        var locationX = Int(location, "X");
        var locationY = Int(location, "Y");
        if (Int(collider, "X") != locationX || Int(collider, "Y") != locationY)
            changes.Add($"synchronized {anchor.Name} collider to editor position");
        collider["X"] = locationX;
        collider["Y"] = locationY;
        collider["Width"] = 16;
        collider["Height"] = 16;
    }

    var sentinel = FindObject("EOTA_Hub_Layout_V10");
    var oldSentinel = FindObject("EOTA_Hub_Layout_V9");
    Expect(sentinel is null || oldSentinel is null,
        "Editor map contains both V9 and V10 sentinels.");
    if (sentinel is null)
    {
        sentinel = oldSentinel ?? throw new InvalidOperationException(
            "Editor map is missing its V9 layout sentinel.");
        sentinel["EntName"] = "EOTA_Hub_Layout_V10";
        changes.Add("advanced layout sentinel to V10");
    }
    sentinel["triggerType"] = 0;
    sentinel["EntEnabled"] = true;
    sentinel["Passable"] = true;

    var entrance = FindMarker("entrance") ?? throw new InvalidOperationException(
        "Editor map is missing its main entrance marker.");
    void UpsertReturnMarker(string name, int x, int y)
    {
        var marker = FindMarker(name);
        if (marker is null)
        {
            marker = Object(entrance.DeepClone(), $"cloned {name} marker");
            marker["EntName"] = name;
            markers.Add(marker);
            changes.Add($"added {name} return marker");
        }
        marker["Direction"] = 4;
        marker["triggerType"] = 0;
        marker["EntEnabled"] = true;
        var collider = Object(marker["Collider"], $"{name} marker collider");
        collider["X"] = x;
        collider["Y"] = y;
        collider["Width"] = 16;
        collider["Height"] = 16;
    }
    UpsertReturnMarker("entrance_team_house", 560, 320);
    UpsertReturnMarker("entrance_post_office", 408, 168);

    var tropicalCount = 0;
    foreach (var decorationLayerNode in Array(map["Decorations"], "decorations"))
    {
        var decorationLayer = Object(decorationLayerNode, "decoration layer");
        foreach (var animNode in Array(decorationLayer["Anims"], "decoration animations"))
        {
            var anim = Object(animNode, "decoration animation");
            var objectAnim = Object(anim["ObjectAnim"], "decoration object animation");
            if (!String(objectAnim, "AnimIndex").StartsWith(
                    "Flowers_Tropical_", StringComparison.Ordinal))
                continue;
            if (Int(objectAnim, "FrameTime") != 7)
                changes.Add("normalized " + String(objectAnim, "AnimIndex") +
                    " animation speed");
            objectAnim["FrameTime"] = 7;
            tropicalCount++;
        }
    }
    Expect(tropicalCount == 5,
        $"Expected five authored tropical flower decorations, found {tropicalCount}.");

    WriteRoot(root, outputPath);
    Console.WriteLine("[EOTA] v10_editor_prepare_result=" + JsonSerializer.Serialize(new
    {
        inputPath = Path.GetFullPath(inputPath),
        outputPath = Path.GetFullPath(outputPath),
        changes,
        tropicalFlowers = tropicalCount,
        groundObjects = objects.Count,
        characters = characters.Count,
        markers = markers.Count
    }));
    return 0;
}

static JsonObject PrepareInteriorRoot(string sourcePath, string assetName,
    string englishName, string germanName, string layerName)
{
    var root = ReadRoot(sourcePath);
    var map = Object(root["Object"], assetName + " map");
    map["AssetName"] = assetName;
    map["Name"] = new JsonObject
    {
        ["DefaultText"] = englishName,
        ["LocalTexts"] = new JsonObject { ["de"] = germanName }
    };
    map["Released"] = true;
    map["Comment"] = "Quest-owned sanitized Echoes of the Abyss interior";
    map["Status"] = new JsonObject();
    map["ActiveChar"] = null;
    NormalizeFrameTimes(map);
    var entities = Array(map["Entities"], assetName + " entity layers");
    Expect(entities.Count == 1, assetName + " must have one entity layer");
    var layer = Object(entities[0], assetName + " entity layer");
    layer["Name"] = layerName;
    layer["Visible"] = true;
    Array(layer["Spawners"], assetName + " spawners").Clear();
    return root;
}

static void SetObjectContract(JsonObject obj, string name, int trigger, bool passable)
{
    obj["EntName"] = name;
    obj["triggerType"] = trigger;
    obj["EntEnabled"] = true;
    obj["Passable"] = passable;
}

static int CreateV9Interiors(string guildHutPath, string postOfficePath,
    string outputDirectory)
{
    Directory.CreateDirectory(outputDirectory);

    var houseRoot = PrepareInteriorRoot(guildHutPath, "eota_team_house",
        "Echohaven Team House", "Echohafen-Teamhaus", "EOTA Team House");
    var houseMap = Object(houseRoot["Object"], "team house map");
    var houseLayer = Object(Array(houseMap["Entities"], "team house layers").Single(),
        "team house layer");
    var houseObjects = Array(houseLayer["GroundObjects"], "team house objects");
    var houseObjectLookup = houseObjects.Select(node => Object(node, "team house object"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    string[] houseObjectNames =
    [
        "South_Exit", "Flower_Left_1", "Flower_Left_2", "Flower_Left_3",
        "Flower_Right_1", "Flower_Right_2", "Flower_Right_3", "Storage",
        "Assembly_1", "Assembly_2", "Assembly_3"
    ];
    var sanitizedHouseObjects = new JsonArray();
    foreach (var name in houseObjectNames)
    {
        var obj = Object(houseObjectLookup[name].DeepClone(), "sanitized house object");
        if (name == "South_Exit")
            SetObjectContract(obj, "South_Exit", 2, false);
        else if (name == "Assembly_1")
            SetObjectContract(obj, "Team_Board", 1, false);
        else if (name == "Assembly_2")
            SetObjectContract(obj, "Team_Board_Side", 0, false);
        else if (name == "Assembly_3")
            SetObjectContract(obj, "Team_Board_Corner", 0, false);
        else if (name == "Storage")
            SetObjectContract(obj, "House_Storage_Prop", 0, false);
        else
            SetObjectContract(obj, name, 0, false);
        sanitizedHouseObjects.Add(obj);
    }
    houseLayer["GroundObjects"] = sanitizedHouseObjects;
    Array(houseLayer["MapChars"], "team house characters").Clear();
    var houseMarkers = Array(houseLayer["Markers"], "team house markers");
    var houseEntrance = houseMarkers.Select(node => Object(node, "team house marker"))
        .Single(node => String(node, "EntName") == "entrance_south").DeepClone();
    houseMarkers.Clear();
    houseMarkers.Add(houseEntrance);
    var houseOutput = Path.Combine(outputDirectory, "eota_team_house.rsground");
    WriteRoot(houseRoot, houseOutput);

    var postRoot = PrepareInteriorRoot(postOfficePath, "eota_post_office",
        "Echohaven Pelipper Station", "Echohafen-Pelipper-Station",
        "EOTA Pelipper Station");
    var postMap = Object(postRoot["Object"], "post office map");
    var postLayer = Object(Array(postMap["Entities"], "post office layers").Single(),
        "post office layer");
    var postObjects = Array(postLayer["GroundObjects"], "post office objects");
    foreach (var node in postObjects)
    {
        var obj = Object(node, "post office object");
        var name = String(obj, "EntName");
        if (name == "South_Exit")
            SetObjectContract(obj, name, 2, false);
        else if (name == "Main_Desk")
            SetObjectContract(obj, "Pelipper_Clerk_Service", 1, false);
        else if (name == "Side_Desk")
            SetObjectContract(obj, "Pelipper_Courier_Service", 1, false);
    }
    var postCharacters = Array(postLayer["MapChars"], "post office characters");
    foreach (var node in postCharacters)
    {
        var character = Object(node, "post office character");
        var oldName = String(character, "EntName");
        character["EntName"] = oldName == "Connect_Owner" ?
            "Pelipper_Clerk" : "Pelipper_Courier";
        character["triggerType"] = 0;
        character["EntEnabled"] = true;
        var data = Object(character["Data"], "post office character data");
        data["ActionEvents"] = new JsonArray();
        data["ScriptVars"] = null;
    }
    var postMarkers = Array(postLayer["Markers"], "post office markers");
    var postEntrance = postMarkers.Select(node => Object(node, "post office marker"))
        .Single(node => String(node, "EntName") == "entrance_south").DeepClone();
    postMarkers.Clear();
    postMarkers.Add(postEntrance);
    var postOutput = Path.Combine(outputDirectory, "eota_post_office.rsground");
    WriteRoot(postRoot, postOutput);

    Console.WriteLine("[EOTA] v9_interior_result=" + JsonSerializer.Serialize(new
    {
        teamHouse = Path.GetFullPath(houseOutput),
        pelipperStation = Path.GetFullPath(postOutput),
        houseObjects = sanitizedHouseObjects.Count,
        houseCharacters = 0,
        postObjects = postObjects.Count,
        postCharacters = postCharacters.Count
    }));
    return 0;
}

static int ValidateV9Interiors(string teamHousePath, string postOfficePath)
{
    void ValidateCommon(JsonObject map, string asset)
    {
        Expect(String(map, "AssetName") == asset, asset + " AssetName changed");
        Expect(Bool(map, "Released"), asset + " must be released");
        Expect(Object(map["Status"], asset + " status").Count == 0 &&
            map["ActiveChar"] is null, asset + " leaked Origins runtime state");
        Expect(Array(map["Entities"], asset + " layers").Count == 1,
            asset + " must have one entity layer");
        Expect(AssertPositiveFrameTimes(map, asset) > 0,
            asset + " exposes no animation timings");
    }

    var house = ReadMap(teamHousePath);
    ValidateCommon(house, "eota_team_house");
    var houseLayer = Object(Array(house["Entities"], "house layers").Single(),
        "house layer");
    var houseObjects = Array(houseLayer["GroundObjects"], "house objects")
        .Select(node => Object(node, "house object"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    string[] expectedHouseObjects =
    [
        "South_Exit", "Flower_Left_1", "Flower_Left_2", "Flower_Left_3",
        "Flower_Right_1", "Flower_Right_2", "Flower_Right_3",
        "House_Storage_Prop", "Team_Board", "Team_Board_Side",
        "Team_Board_Corner"
    ];
    Expect(houseObjects.Keys.ToHashSet(StringComparer.Ordinal)
        .SetEquals(expectedHouseObjects), "Team House object whitelist changed");
    Expect(Int(houseObjects["South_Exit"], "triggerType") == 2 &&
        Int(houseObjects["Team_Board"], "triggerType") == 1,
        "Team House interaction contract changed");
    Expect(houseObjects.Where(pair => pair.Key is not "South_Exit" and not "Team_Board")
        .All(pair => Int(pair.Value, "triggerType") == 0),
        "Team House prop unexpectedly gained a callback");
    Expect(Array(houseLayer["MapChars"], "house characters").Count == 0 &&
        Array(houseLayer["Spawners"], "house spawners").Count == 0,
        "Team House leaked Origins characters or spawners");
    var houseMarkers = Array(houseLayer["Markers"], "house markers");
    Expect(houseMarkers.Count == 1 &&
        String(Object(houseMarkers[0], "house marker"), "EntName") == "entrance_south",
        "Team House entrance marker changed");

    var post = ReadMap(postOfficePath);
    ValidateCommon(post, "eota_post_office");
    var postLayer = Object(Array(post["Entities"], "post layers").Single(),
        "post layer");
    var postObjects = Array(postLayer["GroundObjects"], "post objects")
        .Select(node => Object(node, "post object"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    Expect(postObjects.Keys.ToHashSet(StringComparer.Ordinal).SetEquals(new[]
        { "South_Exit", "Pelipper_Clerk_Service", "Pelipper_Courier_Service" }),
        "Pelipper Station object whitelist changed");
    Expect(Int(postObjects["South_Exit"], "triggerType") == 2 &&
        Int(postObjects["Pelipper_Clerk_Service"], "triggerType") == 1 &&
        Int(postObjects["Pelipper_Courier_Service"], "triggerType") == 1,
        "Pelipper Station interaction contract changed");
    var postCharacters = Array(postLayer["MapChars"], "post characters")
        .Select(node => Object(node, "post character"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    Expect(postCharacters.Keys.ToHashSet(StringComparer.Ordinal).SetEquals(
        new[] { "Pelipper_Clerk", "Pelipper_Courier" }) &&
        postCharacters.Values.All(character =>
            String(Object(Object(character["Data"], "Pelipper data")["BaseForm"],
                "Pelipper form"), "Species") == "pelipper" &&
            Int(character, "triggerType") == 0),
        "Pelipper Station character contract changed");
    Expect(Array(postLayer["Spawners"], "post spawners").Count == 0,
        "Pelipper Station leaked Origins spawners");
    var postMarkers = Array(postLayer["Markers"], "post markers");
    Expect(postMarkers.Count == 1 &&
        String(Object(postMarkers[0], "post marker"), "EntName") == "entrance_south",
        "Pelipper Station entrance marker changed");

    Console.WriteLine("[EOTA] v9_interior_validation_result=" +
        JsonSerializer.Serialize(new
        {
            teamHouseObjects = houseObjects.Count,
            teamHouseCharacters = 0,
            pelipperObjects = postObjects.Count,
            pelipperCharacters = postCharacters.Count,
            originsStoryEntities = 0,
            passed = true
        }));
    return 0;
}

static int RepairEditorEntities(string canonicalPath, string editorPath)
{
    var canonical = ReadMap(canonicalPath);
    var editorRoot = ReadRoot(editorPath);
    var editor = Object(editorRoot["Object"], "editor map");
    var canonicalLayer = Object(Array(canonical["Entities"], "canonical entity layers")[0],
        "canonical entity layer");
    var editorLayer = Object(Array(editor["Entities"], "editor entity layers")[0],
        "editor entity layer");
    var canonicalObjects = Array(canonicalLayer["GroundObjects"], "canonical ground objects")
        .Select(node => Object(node, "canonical ground object"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    var editorObjects = Array(editorLayer["GroundObjects"], "editor ground objects");

    JsonObject? FindEditorObject(string name) => editorObjects
        .Select(node => Object(node, "editor ground object"))
        .SingleOrDefault(node => String(node, "EntName") == name);

    var changes = new List<string>();
    var cafe = FindEditorObject("Cafe_Service");
    var spindaService = FindEditorObject("Spinda_Service");
    if (cafe is null && spindaService is not null)
    {
        spindaService["EntName"] = "Cafe_Service";
        cafe = spindaService;
        changes.Add("renamed Spinda_Service to Cafe_Service");
    }

    string[] actionNames =
    [
        "Abyss_Gate", "Assembly_Service", "Kecleon_Stall", "Recruitment_Focus",
        "Timburr_Site", "Bank_Service", "Storage_Service", "Training_Service",
        "Audino_Service", "Cafe_Service", "Bidoof_Service", "Noctowl_Service",
        "Klefki_Service", "Kirlia_Service", "Croagunk_Service", "Combee_Service",
        "Porygon2_Service", "Makuhita_Service"
    ];
    string[] legacyScaffoldVisualNames =
    [
        "Stump_Table_West", "Stump_Table_East", "Bidoof_Table", "Bidoof_Supplies"
    ];

    foreach (var name in actionNames)
    {
        var obj = FindEditorObject(name);
        if (obj is null)
        {
            if (!canonicalObjects.TryGetValue(name, out var canonicalObject))
                throw new InvalidOperationException(
                    $"Canonical map is missing GroundObject '{name}'.");
            obj = Object(canonicalObject.DeepClone(), $"cloned {name}");
            editorObjects.Add(obj);
            changes.Add($"added {name}");
        }
        obj["EntEnabled"] = true;
        if (actionNames.Contains(name, StringComparer.Ordinal))
        {
            if (Int(obj, "triggerType") != 1)
                changes.Add($"set {name} trigger to Action");
            obj["triggerType"] = 1;
            obj["Passable"] = false;
        }
    }

    var kirliaService = FindEditorObject("Kirlia_Service");
    if (kirliaService is not null)
    {
        var collider = Object(kirliaService["Collider"], "Kirlia service collider");
        if (Int(collider, "X") == 783)
        {
            collider["X"] = 784;
            changes.Add("aligned Kirlia_Service to collision grid X=784");
        }
    }

    for (var index = editorObjects.Count - 1; index >= 0; index--)
    {
        var obj = Object(editorObjects[index], "editor ground object");
        var name = String(obj, "EntName");
        if (!legacyScaffoldVisualNames.Contains(name, StringComparer.Ordinal))
            continue;
        editorObjects.RemoveAt(index);
        changes.Add($"removed {name}");
    }

    var temporary = editorPath + ".entity-repair-" + Guid.NewGuid().ToString("N");
    try
    {
        using (var stream = File.Create(temporary))
        using (var writer = new Utf8JsonWriter(stream))
            editorRoot.WriteTo(writer);
        File.Move(temporary, editorPath, true);
    }
    finally
    {
        if (File.Exists(temporary))
            File.Delete(temporary);
    }

    Console.WriteLine("[EOTA] ground_entity_repair_result=" + JsonSerializer.Serialize(new
    {
        editorPath = Path.GetFullPath(editorPath),
        changes,
        groundObjects = editorObjects.Count
    }));
    return 0;
}

static int IntegrateAssemblyService(string mapPath)
{
    var root = ReadRoot(mapPath);
    var map = Object(root["Object"], "authored map");
    var layer = Object(Array(map["Entities"], "entity layers")[0], "entity layer");
    var objects = Array(layer["GroundObjects"], "ground objects");
    var characters = Array(layer["MapChars"], "map characters");

    JsonObject? FindObject(string name) => objects
        .Select(node => Object(node, "ground object"))
        .SingleOrDefault(node => String(node, "EntName") == name);
    JsonObject? FindCharacter(string name) => characters
        .Select(node => Object(node, "map character"))
        .SingleOrDefault(node => String(node, "EntName") == name);

    var changes = new List<string>();
    var postOffice = FindObject("Post_Office");
    if (postOffice is null)
    {
        postOffice = FindObject("Team_House")
            ?? throw new InvalidOperationException(
                "Authored map contains neither Post_Office nor legacy Team_House.");
        postOffice["EntName"] = "Post_Office";
        changes.Add("reserved legacy Team_House as passive Post_Office");
    }
    postOffice["triggerType"] = 0;
    postOffice["Passable"] = false;
    postOffice["EntEnabled"] = true;

    var assembly = FindObject("Assembly_Service");
    if (assembly is null)
    {
        assembly = FindObject("PlayerHouse")
            ?? throw new InvalidOperationException(
                "Authored map contains neither Assembly_Service nor PlayerHouse anchor.");
        assembly["EntName"] = "Assembly_Service";
        changes.Add("promoted PlayerHouse prop to Assembly_Service");
    }
    assembly["triggerType"] = 1;
    assembly["Passable"] = false;
    assembly["EntEnabled"] = true;
    var assemblyCollider = Object(assembly["Collider"], "assembly collider");
    assemblyCollider["X"] = 560;
    assemblyCollider["Y"] = 304;
    assemblyCollider["Width"] = 16;
    assemblyCollider["Height"] = 16;

    var chatot = FindCharacter("Chatot")
        ?? throw new InvalidOperationException("Authored map is missing Chatot.");
    var chatotLoc = Object(chatot["serializationLoc"], "Chatot location");
    var chatotCollider = Object(chatot["Collider"], "Chatot collider");
    foreach (var loc in new[] { chatotLoc, chatotCollider })
    {
        loc["X"] = 544;
        loc["Y"] = 304;
    }
    changes.Add("positioned Chatot beside Assembly_Service at 544:304");

    var temporary = mapPath + ".p4-integration-" + Guid.NewGuid().ToString("N");
    try
    {
        using (var stream = File.Create(temporary))
        using (var writer = new Utf8JsonWriter(stream))
            root.WriteTo(writer);
        File.Move(temporary, mapPath, true);
    }
    finally
    {
        if (File.Exists(temporary))
            File.Delete(temporary);
    }

    Console.WriteLine("[EOTA] assembly_integration_result=" + JsonSerializer.Serialize(new
    {
        mapPath = Path.GetFullPath(mapPath),
        changes,
        assembly = "Assembly_Service@560:304",
        chatot = "544:304",
        reserved = "Post_Office"
    }));
    return 0;
}

static int IntegrateP5Facilities(string mapPath)
{
    var root = ReadRoot(mapPath);
    var map = Object(root["Object"], "authored map");
    var layer = Object(Array(map["Entities"], "entity layers")[0], "entity layer");
    var objects = Array(layer["GroundObjects"], "ground objects");
    var characters = Array(layer["MapChars"], "map characters");

    JsonObject? FindObject(string name) => objects
        .Select(node => Object(node, "ground object"))
        .SingleOrDefault(node => String(node, "EntName") == name);
    JsonObject? FindCharacter(string name) => characters
        .Select(node => Object(node, "map character"))
        .SingleOrDefault(node => String(node, "EntName") == name);

    var changes = new List<string>();
    var oldSentinel = FindObject("EOTA_Hub_Layout_V6");
    var sentinel = FindObject("EOTA_Hub_Layout_V7") ??
        FindObject("EOTA_Hub_Layout_V8");
    if (sentinel is null)
    {
        sentinel = oldSentinel
            ?? throw new InvalidOperationException("Authored map is missing its layout sentinel.");
        sentinel["EntName"] = "EOTA_Hub_Layout_V7";
        changes.Add("advanced layout sentinel to V7");
    }

    var serviceTemplate = FindObject("Kirlia_Service")
        ?? throw new InvalidOperationException("Authored map is missing the service template.");
    var characterTemplate = FindCharacter("Kirlia")
        ?? throw new InvalidOperationException("Authored map is missing the NPC template.");
    var facilities = new[]
    {
        (Name: "Croagunk", Species: "croagunk", Gender: 1, X: 256, Y: 608),
        (Name: "Combee", Species: "combee", Gender: 2, X: 416, Y: 608),
        (Name: "Porygon2", Species: "porygon2", Gender: 0, X: 672, Y: 608),
        (Name: "Makuhita", Species: "makuhita", Gender: 1, X: 848, Y: 608)
    };
    foreach (var facility in facilities)
    {
        var serviceName = facility.Name + "_Service";
        var service = FindObject(serviceName);
        if (service is null)
        {
            service = Object(serviceTemplate.DeepClone(), serviceName);
            service["EntName"] = serviceName;
            objects.Add(service);
            changes.Add("added neutral " + serviceName);
        }
        service["triggerType"] = 1;
        service["Passable"] = false;
        service["EntEnabled"] = true;
        var serviceCollider = Object(service["Collider"], serviceName + " collider");
        serviceCollider["X"] = facility.X;
        serviceCollider["Y"] = facility.Y + 32;
        serviceCollider["Width"] = 16;
        serviceCollider["Height"] = 16;

        var character = FindCharacter(facility.Name);
        if (character is null)
        {
            character = Object(characterTemplate.DeepClone(), facility.Name);
            character["EntName"] = facility.Name;
            characters.Add(character);
            changes.Add("added neutral " + facility.Name);
        }
        character["triggerType"] = 0;
        character["EntEnabled"] = true;
        var data = Object(character["Data"], facility.Name + " data");
        var form = Object(data["BaseForm"], facility.Name + " form");
        form["Species"] = facility.Species;
        form["Gender"] = facility.Gender;
        var loc = Object(character["serializationLoc"], facility.Name + " location");
        var characterCollider = Object(character["Collider"], facility.Name + " collider");
        foreach (var position in new[] { loc, characterCollider })
        {
            position["X"] = facility.X;
            position["Y"] = facility.Y;
        }
    }

    var temporary = mapPath + ".p5-integration-" + Guid.NewGuid().ToString("N");
    try
    {
        using (var stream = File.Create(temporary))
        using (var writer = new Utf8JsonWriter(stream))
            root.WriteTo(writer);
        File.Move(temporary, mapPath, true);
    }
    finally
    {
        if (File.Exists(temporary))
            File.Delete(temporary);
    }

    Console.WriteLine("[EOTA] p5_facility_integration_result=" +
        JsonSerializer.Serialize(new
        {
            mapPath = Path.GetFullPath(mapPath),
            changes,
            services = facilities.Select(value => value.Name + "_Service").ToArray(),
            characters = facilities.Select(value => value.Name).ToArray()
        }));
    return 0;
}

static int IntegrateP6Population(string mapPath)
{
    var root = ReadRoot(mapPath);
    var map = Object(root["Object"], "authored map");
    var layer = Object(Array(map["Entities"], "entity layers")[0], "entity layer");
    var objects = Array(layer["GroundObjects"], "ground objects");
    var characters = Array(layer["MapChars"], "map characters");
    JsonObject? FindObject(string name) => objects
        .Select(node => Object(node, "ground object"))
        .SingleOrDefault(node => String(node, "EntName") == name);
    JsonObject? FindCharacter(string name) => characters
        .Select(node => Object(node, "map character"))
        .SingleOrDefault(node => String(node, "EntName") == name);

    var changes = new List<string>();
    var sentinel = FindObject("EOTA_Hub_Layout_V8");
    if (sentinel is null)
    {
        sentinel = FindObject("EOTA_Hub_Layout_V7")
            ?? throw new InvalidOperationException("Authored map is missing its V7 layout sentinel.");
        sentinel["EntName"] = "EOTA_Hub_Layout_V8";
        changes.Add("advanced layout sentinel to V8");
    }
    var template = FindCharacter("Kirlia")
        ?? throw new InvalidOperationException("Authored map is missing the NPC template.");
    var population = new[]
    {
        (Name: "Visitor_Sentret", Species: "sentret", Gender: 1, X: 840, Y: 256),
        (Name: "Visitor_Rattata", Species: "rattata", Gender: 2, X: 856, Y: 256),
        (Name: "Visitor_Zigzagoon", Species: "zigzagoon", Gender: 1, X: 872, Y: 256),
        (Name: "Builder_Machop", Species: "machop", Gender: 1, X: 936, Y: 256),
        (Name: "Builder_Geodude", Species: "geodude", Gender: 1, X: 952, Y: 256),
        (Name: "Builder_Diglett", Species: "diglett", Gender: 1, X: 968, Y: 256),
        (Name: "Garden_Budew", Species: "budew", Gender: 2, X: 840, Y: 320),
        (Name: "Garden_Bellossom", Species: "bellossom", Gender: 2, X: 856, Y: 320),
        (Name: "Garden_Sunflora", Species: "sunflora", Gender: 2, X: 872, Y: 320),
        (Name: "Resident_Marill", Species: "marill", Gender: 2, X: 936, Y: 320),
        (Name: "Resident_Skitty", Species: "skitty", Gender: 2, X: 952, Y: 320),
        (Name: "Resident_Togetic", Species: "togetic", Gender: 1, X: 968, Y: 320)
    };
    foreach (var entry in population)
    {
        var character = FindCharacter(entry.Name);
        if (character is null)
        {
            character = Object(template.DeepClone(), entry.Name);
            character["EntName"] = entry.Name;
            characters.Add(character);
            changes.Add("added grouped ambient " + entry.Name);
        }
        character["triggerType"] = 0;
        character["EntEnabled"] = true;
        var data = Object(character["Data"], entry.Name + " data");
        var form = Object(data["BaseForm"], entry.Name + " form");
        form["Species"] = entry.Species;
        form["Gender"] = entry.Gender;
        var loc = Object(character["serializationLoc"], entry.Name + " location");
        var collider = Object(character["Collider"], entry.Name + " collider");
        foreach (var position in new[] { loc, collider })
        {
            position["X"] = entry.X;
            position["Y"] = entry.Y;
        }
    }

    var temporary = mapPath + ".p6-integration-" + Guid.NewGuid().ToString("N");
    try
    {
        using (var stream = File.Create(temporary))
        using (var writer = new Utf8JsonWriter(stream))
            root.WriteTo(writer);
        File.Move(temporary, mapPath, true);
    }
    finally
    {
        if (File.Exists(temporary))
            File.Delete(temporary);
    }
    Console.WriteLine("[EOTA] p6_population_integration_result=" +
        JsonSerializer.Serialize(new
        {
            mapPath = Path.GetFullPath(mapPath), changes,
            groups = new[] { "Curious", "Builders", "Garden", "Residents" },
            characters = population.Select(value => value.Name).ToArray()
        }));
    return 0;
}

if (args.Length == 3 && args[0] == "--prepare-v10-editor-map")
    return PrepareV10EditorMap(Path.GetFullPath(args[1]), Path.GetFullPath(args[2]));
if (args.Length == 4 && args[0] == "--create-v9-interiors")
    return CreateV9Interiors(Path.GetFullPath(args[1]), Path.GetFullPath(args[2]),
        Path.GetFullPath(args[3]));
if (args.Length == 3 && args[0] == "--validate-v9-interiors")
    return ValidateV9Interiors(Path.GetFullPath(args[1]), Path.GetFullPath(args[2]));
if (args.Length == 3 && args[0] == "--repair-entities")
    return RepairEditorEntities(Path.GetFullPath(args[1]), Path.GetFullPath(args[2]));
if (args.Length == 2 && args[0] == "--integrate-assembly")
    return IntegrateAssemblyService(Path.GetFullPath(args[1]));
if (args.Length == 2 && args[0] == "--integrate-p5-facilities")
    return IntegrateP5Facilities(Path.GetFullPath(args[1]));
if (args.Length == 2 && args[0] == "--integrate-p6-population")
    return IntegrateP6Population(Path.GetFullPath(args[1]));

if (args.Length != 2)
{
    Console.Error.WriteLine("Usage: Eota.GroundImportSmoke <base_camp_2.rsground> <eota_echohaven.rsground>");
    return 2;
}

try
{
    var sourcePath = Path.GetFullPath(args[0]);
    var outputPath = Path.GetFullPath(args[1]);
    Expect(File.Exists(sourcePath), $"Pinned source is missing at '{sourcePath}'.");
    Expect(File.Exists(outputPath), $"Generated ground is missing at '{outputPath}'.");
    var sourceHash = Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(sourcePath)));
    Expect(sourceHash == ExpectedSourceHash,
        $"Pinned source hash mismatch: expected {ExpectedSourceHash}, got {sourceHash}.");
    var outputHash = Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(outputPath)));

    var output = ReadMap(outputPath);
    Expect(String(output, "AssetName") == "eota_echohaven", "Unexpected output AssetName.");
    Expect(Int(output, "TexSize") == 1, "Echohaven must retain Base Town TexSize 1.");
    Expect(String(Object(output["Name"], "map name"), "DefaultText") == "Echohaven",
        "Echohaven default map name is missing.");
    Expect(Bool(output, "Released"), "Echohaven ground must be released.");
    Expect(Object(output["Status"], "map status").Count == 0,
        "Origins map-status gameplay state leaked into Echohaven.");
    Expect(output["ActiveChar"] is null,
        "Origins active-character state leaked into Echohaven.");

    var layers = Array(output["Layers"], "map layers");
    Expect(layers.Count >= 1, "Echohaven must retain at least one visual layer.");
    foreach (var layer in layers)
    {
        var tiles = Array(Object(layer, "map layer")["Tiles"], "map tiles");
        Expect(tiles.Count == 138 && Array(tiles[0], "map tile column").Count == 96,
            "Every Echohaven visual layer must remain 138x96.");
    }
    var decorations = Array(output["Decorations"], "decorations");
    var decorationCount = decorations.Sum(layer =>
        Array(Object(layer, "decoration layer")["Anims"], "decoration animations").Count);

    var entities = Array(output["Entities"], "entity layers");
    Expect(entities.Count == 1, "Echohaven must contain exactly one sanitized entity layer.");
    var entityLayer = Object(entities[0], "entity layer");
    Expect(String(entityLayer, "Name") == "EOTA Hub" && Bool(entityLayer, "Visible"),
        "The sanitized EOTA entity layer contract is invalid.");
    var objects = Array(entityLayer["GroundObjects"], "ground objects")
        .Select(node => Object(node, "ground object"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    var characters = Array(entityLayer["MapChars"], "map characters")
        .Select(node => Object(node, "map character"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    var spawners = Array(entityLayer["Spawners"], "spawners");
    var markers = Array(entityLayer["Markers"], "markers");

    var actionSpecs = new Dictionary<string, (int X, int Y, int Width, int Height, string Anim)>
    {
        ["Abyss_Gate"] = (435, 258, 40, 24, "Mission_Board"),
        ["Team_House_Entrance"] = (560, 304, 16, 16, "House_Normal"),
        ["Post_Office"] = (408, 152, 16, 16, ""),
        ["Kecleon_Stall"] = (240, 512, 16, 16, ""),
        ["Recruitment_Focus"] = (240, 144, 16, 16, ""),
        ["Timburr_Site"] = (576, 144, 16, 16, ""),
        ["Bank_Service"] = (464, 528, 16, 16, ""),
        ["Storage_Service"] = (576, 512, 24, 16, ""),
        ["Training_Service"] = (352, 528, 16, 16, ""),
        ["Audino_Service"] = (736, 313, 16, 16, ""),
        ["Cafe_Service"] = (880, 529, 16, 16, ""),
        ["Bidoof_Service"] = (1008, 528, 16, 16, ""),
        ["Noctowl_Service"] = (800, 144, 16, 16, ""),
        ["Klefki_Service"] = (960, 144, 16, 16, ""),
        ["Kirlia_Service"] = (784, 513, 16, 16, ""),
        ["Croagunk_Service"] = (944, 296, 16, 16, ""),
        ["Combee_Service"] = (256, 280, 16, 16, ""),
        ["Porygon2_Service"] = (104, 312, 16, 16, ""),
        ["Makuhita_Service"] = (840, 280, 16, 16, "")
    };
    var touchSpecs = new Dictionary<string, (int X, int Y, int Width, int Height, string Anim)>
    {
        ["West_Expedition_Exit"] = (0, 0, 4, 768, ""),
        ["North_Expedition_Exit"] = (0, 0, 1104, 4, ""),
        ["East_Expedition_Exit"] = (1100, 0, 4, 768, "")
    };
    var passiveSpecs = new Dictionary<string, (int X, int Y, int Width, int Height, string Anim)>
    {
        ["EOTA_Hub_Layout_V10"] = (8, 8, 1, 1, ""),
        ["Noctowl_Board"] = (841, 155, 40, 24, "Mission_Board"),
        ["Klefki_Chest"] = (997, 127, 40, 40, "Chest")
    };
    var expectedObjectNames = actionSpecs.Keys.Concat(touchSpecs.Keys)
        .Concat(passiveSpecs.Keys).ToHashSet(StringComparer.Ordinal);
    var actualObjectNames = objects.Keys.ToHashSet(StringComparer.Ordinal);
    var missingObjectNames = expectedObjectNames.Except(actualObjectNames)
        .Order(StringComparer.Ordinal).ToArray();
    var extraObjectNames = actualObjectNames.Except(expectedObjectNames)
        .Order(StringComparer.Ordinal).ToArray();
    Expect(missingObjectNames.Length == 0,
        $"Echohaven is missing required GroundObjects. " +
        $"Missing: [{string.Join(", ", missingObjectNames)}]. " +
        $"Extra: [{string.Join(", ", extraObjectNames)}].");

    foreach (var name in extraObjectNames)
    {
        var obj = objects[name];
        Expect(Int(obj, "triggerType") == 0,
            $"User-authored visual GroundObject '{name}' must remain passive.");
    }

    foreach (var (name, spec) in actionSpecs.Concat(touchSpecs).Concat(passiveSpecs))
    {
        var obj = objects[name];
        var bounds = Rect(obj);
        Expect(bounds.Width > 0 && bounds.Height > 0 && bounds.X >= 0 && bounds.Y >= 0 &&
            bounds.X + bounds.Width <= 1104 && bounds.Y + bounds.Height <= 768,
            $"GroundObject '{name}' has invalid or out-of-bounds geometry.");
        Expect(String(Object(obj["ObjectAnim"], $"{name} animation"), "AnimIndex") == spec.Anim,
            $"GroundObject '{name}' has unexpected graphics.");
        Expect(Bool(obj, "EntEnabled"), $"GroundObject '{name}' must be enabled.");
        var expectedPassable = name == "EOTA_Hub_Layout_V10";
        Expect(Bool(obj, "Passable") == expectedPassable,
            $"GroundObject '{name}' has an unexpected passability contract.");
        var expectedTrigger = actionSpecs.ContainsKey(name) ? 1 :
            touchSpecs.ContainsKey(name) ? 2 : 0;
        Expect(Int(obj, "triggerType") == expectedTrigger,
            $"GroundObject '{name}' has trigger {Int(obj, "triggerType")}, expected {expectedTrigger}.");
    }
    Expect(objects.Values.Count(obj => Int(obj, "triggerType") == 1) == 19,
        "Echohaven must have exactly nineteen Action GroundObjects.");
    Expect(objects.Values.Count(obj => Int(obj, "triggerType") == 2) == 3,
        "Echohaven must have exactly three Touch expedition exits.");
    Expect(objects.Values.Count(obj => Int(obj, "triggerType") == 0) >= passiveSpecs.Count,
        "Echohaven must retain its required passive anchors.");

    var characterSpecs = new Dictionary<string, (string Species, int X, int Y)>
    {
        ["Xatu"] = ("xatu", 240, 128),
        ["Kecleon"] = ("kecleon", 240, 496),
        ["Timburr"] = ("timburr", 576, 126),
        ["Duskull"] = ("duskull", 464, 512),
        ["Kangaskhan"] = ("kangaskhan", 580, 496),
        ["Electivire"] = ("electivire", 352, 512),
        ["Dusknoir"] = ("dusknoir", 119, 639),
        ["Celebi"] = ("celebi", 368, 281),
        ["Chatot"] = ("chatot", 492, 272),
        ["Audino"] = ("audino", 736, 295),
        ["Spinda"] = ("spinda", 880, 512),
        ["Bidoof"] = ("bidoof", 1008, 512),
        ["Noctowl"] = ("noctowl", 800, 127),
        ["Klefki"] = ("klefki", 960, 128),
        ["Kirlia"] = ("kirlia", 783, 496),
        ["Croagunk"] = ("croagunk", 944, 280),
        ["Combee"] = ("combee", 256, 264),
        ["Porygon2"] = ("porygon2", 104, 297),
        ["Makuhita"] = ("makuhita", 840, 264),
        ["Visitor_Sentret"] = ("sentret", 647, 637),
        ["Visitor_Rattata"] = ("rattata", 607, 660),
        ["Visitor_Zigzagoon"] = ("zigzagoon", 602, 599),
        ["Builder_Machop"] = ("machop", 73, 428),
        ["Builder_Geodude"] = ("geodude", 115, 432),
        ["Builder_Diglett"] = ("diglett", 94, 399),
        ["Garden_Budew"] = ("budew", 788, 422),
        ["Garden_Bellossom"] = ("bellossom", 708, 422),
        ["Garden_Sunflora"] = ("sunflora", 709, 397),
        ["Resident_Marill"] = ("marill", 111, 171),
        ["Resident_Skitty"] = ("skitty", 704, 535),
        ["Resident_Togetic"] = ("togetic", 88, 545)
    };
    var talkingCharacters = new HashSet<string>(StringComparer.Ordinal)
    {
        "Chatot", "Visitor_Sentret", "Visitor_Rattata", "Visitor_Zigzagoon",
        "Builder_Machop", "Builder_Geodude", "Builder_Diglett", "Garden_Budew",
        "Garden_Bellossom", "Garden_Sunflora", "Resident_Marill",
        "Resident_Skitty", "Resident_Togetic", "Dusknoir", "Celebi"
    };
    Expect(characters.Count == characterSpecs.Count &&
        characters.Keys.ToHashSet(StringComparer.Ordinal).SetEquals(characterSpecs.Keys),
        "Echohaven MapChar whitelist differs from the thirty-one canonical visual NPCs.");
    foreach (var (name, spec) in characterSpecs)
    {
        var character = characters[name];
        var expectedTrigger = talkingCharacters.Contains(name) ? 1 : 0;
        Expect(Int(character, "triggerType") == expectedTrigger,
            $"Visual NPC '{name}' must have TriggerType {expectedTrigger}.");
        Expect(Bool(character, "EntEnabled"), $"Visual NPC '{name}' must be enabled.");
        var loc = CharacterLoc(character);
        Expect(loc.X >= 0 && loc.Y >= 0 && loc.X + 16 <= 1104 && loc.Y + 16 <= 768,
            $"Visual NPC '{name}' is outside the authored map.");
        var data = Object(character["Data"], $"{name} character data");
        Expect(String(Object(data["BaseForm"], $"{name} base form"), "Species") == spec.Species,
            $"Visual NPC '{name}' has the wrong species.");
        Expect(Array(data["ActionEvents"], $"{name} action events").Count == 0 &&
            data["ScriptVars"] is null,
            $"Visual NPC '{name}' retained Origins callbacks or script variables.");
    }
    foreach (var anchor in new[]
    {
        (Name: "Dusknoir", X: 119, Y: 639, Direction: 5),
        (Name: "Celebi", X: 368, Y: 281, Direction: 0)
    })
    {
        var character = characters[anchor.Name];
        Expect(CharacterLoc(character) == (anchor.X, anchor.Y),
            $"{anchor.Name} editor position was not preserved.");
        Expect(Rect(character) == (anchor.X, anchor.Y, 16, 16),
            $"{anchor.Name} collider was not synchronized to its editor position.");
        Expect(Int(character, "serializationDir") == anchor.Direction,
            $"{anchor.Name} editor direction was not preserved.");
    }
    Expect(spawners.Count == 0, "All Origins assembly spawners must be removed.");
    Expect(markers.Count == 3, "Echohaven must contain exactly three markers.");
    var markerLookup = markers.Select(node => Object(node, "ground marker"))
        .ToDictionary(node => String(node, "EntName"), StringComparer.Ordinal);
    Expect(markerLookup.Keys.ToHashSet(StringComparer.Ordinal).SetEquals(
        new[] { "entrance", "entrance_team_house", "entrance_post_office" }),
        "Echohaven marker names differ from the V10 contract.");
    var marker = markerLookup["entrance"];
    var markerBounds = Rect(marker);
    Expect(String(marker, "EntName") == "entrance" &&
        markerBounds.Width == 16 && markerBounds.Height == 16 &&
        markerBounds.X >= 0 && markerBounds.Y >= 0 &&
        markerBounds.X + markerBounds.Width <= 1104 &&
        markerBounds.Y + markerBounds.Height <= 768 &&
        Int(marker, "triggerType") == 0,
        "Echohaven entrance marker contract is invalid.");
    Expect(Rect(markerLookup["entrance_team_house"]) == (560, 320, 16, 16) &&
        Rect(markerLookup["entrance_post_office"]) == (408, 168, 16, 16),
        "Echohaven building return markers moved from their authored doors.");

    var frameTimeCount = AssertPositiveFrameTimes(output, "Object");
    Expect(frameTimeCount > 0, "The authored map exposes no animation timings.");
    var tropicalFlowers = decorations
        .SelectMany(layer => Array(Object(layer, "decoration layer")["Anims"],
            "decoration animations"))
        .Select(node => Object(Object(node, "decoration animation")["ObjectAnim"],
            "decoration object animation"))
        .Where(anim => String(anim, "AnimIndex").StartsWith(
            "Flowers_Tropical_", StringComparison.Ordinal))
        .ToArray();
    Expect(tropicalFlowers.Length == 5 &&
        tropicalFlowers.All(anim => Int(anim, "FrameTime") == 7),
        "All five tropical flowers must use the authored FrameTime 7.");

    var obstacles = Array(output["obstacles"], "obstacles");
    Expect(obstacles.Count == 138 && Array(obstacles[0], "obstacle column").Count == 96,
        "East-wing obstacle dimensions changed.");
    var entranceAnchor = (X: markerBounds.X / CollisionCellSize,
        Y: markerBounds.Y / CollisionCellSize);
    var collisionBlockers = objects.Values.Where(obj => !Bool(obj, "Passable")).Select(Rect).Concat(
        characters.Values.Select(character =>
        {
            var loc = CharacterLoc(character);
            return (loc.X, loc.Y, Width: 16, Height: 16);
        }));
    var reachable = ReachableActorFootprints(
        obstacles, collisionBlockers, entranceAnchor.X, entranceAnchor.Y);
    Expect(reachable.Count > 1_000,
        "The entrance's 16x16 actor footprint is isolated from Base Town.");
    foreach (var name in new[] { "Dusknoir", "Celebi" })
    {
        var interactionCount = CountReachableInteractionFootprints(
            Rect(characters[name]), reachable);
        Expect(interactionCount > 0,
            $"Story anchor '{name}' has no reachable interaction approach.");
    }
    var stationInteractionCounts = new SortedDictionary<string, int>(StringComparer.Ordinal);
    foreach (var name in actionSpecs.Keys)
    {
        // Ground Editor authors may place a collider between collision-grid
        // anchors.  PMDO can still approach it within the next eight-pixel
        // movement step, so retain the authored pixels instead of snapping it.
        var interactionCount = CountReachableInteractionFootprints(
            Rect(objects[name]), reachable);
        stationInteractionCounts[name] = interactionCount;
        var bounds = Rect(objects[name]);
        var distanceFromEntry = Math.Abs(bounds.X - markerBounds.X) +
            Math.Abs(bounds.Y - markerBounds.Y);
        Expect(distanceFromEntry <= 900,
            $"Action GroundObject '{name}' is outside the planned east-wing radius.");
    }
    var unreachableStations = stationInteractionCounts
        .Where(pair => pair.Value == 0).Select(pair => pair.Key).ToArray();
    var unreachableDetails = unreachableStations.Select(name =>
    {
        var bounds = Rect(objects[name]);
        var nearest = reachable.OrderBy(loc =>
                Math.Abs(loc.X * CollisionCellSize - bounds.X) +
                Math.Abs(loc.Y * CollisionCellSize - bounds.Y))
            .Take(6)
            .Select(loc => $"{loc.X * CollisionCellSize}:{loc.Y * CollisionCellSize}");
        return $"{name} bounds={bounds.X}:{bounds.Y}:{bounds.Width}:{bounds.Height} " +
            $"nearest-player-anchors=[{string.Join(",", nearest)}]";
    });
    Expect(unreachableStations.Length == 0,
        "Action GroundObjects without a reachable adjacent 16x16 actor footprint: " +
        string.Join("; ", unreachableDetails) + ".");
    var expeditionExitApproaches = touchSpecs.Keys.ToDictionary(
        name => name,
        name => CountReachableTouchApproaches(Rect(objects[name]), reachable),
        StringComparer.Ordinal);
    Expect(expeditionExitApproaches.Values.Count(count => count > 0) >= 1,
        "Echohaven must retain at least one reachable expedition exit.");

    var obstacleWidth = obstacles.Count;
    var obstacleHeight = Array(obstacles[0], "obstacle column").Count;
    var reachableBoundary = reachable.Where(loc =>
        loc.X <= 0 || loc.Y <= 0 ||
        loc.X + ActorFootprintCells >= obstacleWidth ||
        loc.Y + ActorFootprintCells >= obstacleHeight).ToArray();
    Expect(reachableBoundary.Length == 0,
        "A reachable 16x16 actor footprint touches or crosses the map perimeter despite the EOTA boundary blockers: " +
        string.Join(",", reachableBoundary.Take(12).Select(loc => $"{loc.X}:{loc.Y}")));
    Expect(Rect(objects["West_Expedition_Exit"]) == (0, 0, 4, 768) &&
        Rect(objects["North_Expedition_Exit"]) == (0, 0, 1104, 4) &&
        Rect(objects["East_Expedition_Exit"]) == (1100, 0, 4, 768),
        "The expedition exits do not seal every reachable perimeter path.");

    var coveredCollisionCells = reachable
        .SelectMany(anchor => Enumerable.Range(0, ActorFootprintCells)
            .SelectMany(offsetX => Enumerable.Range(0, ActorFootprintCells)
                .Select(offsetY => (anchor.X + offsetX, anchor.Y + offsetY))))
        .ToHashSet();

    Console.WriteLine("[EOTA] ground_import_smoke_result=" + JsonSerializer.Serialize(new
    {
        schemaVersion = 1,
        sourceHash,
        outputHash,
        asset = String(output, "AssetName"),
        size = "138x96",
        groundPixels = "1104x768",
        visualLayers = layers.Count,
        decorations = decorationCount,
        groundObjects = objects.Count,
        actions = objects.Values.Count(obj => Int(obj, "triggerType") == 1),
        touchObjects = objects.Values.Count(obj => Int(obj, "triggerType") == 2),
        passiveObjects = objects.Values.Count(obj => Int(obj, "triggerType") == 0),
        requiredPassiveObjects = passiveSpecs.Count,
        mapChars = characters.Count,
        spawners = spawners.Count,
        markers = markers.Count,
        positiveFrameTimes = frameTimeCount,
        actorFootprint = "16x16",
        collisionCell = "8x8",
        visualNpcBlockers = characterSpecs.Count,
        entranceAnchor = $"{entranceAnchor.X},{entranceAnchor.Y}",
        reachableActorFootprints = reachable.Count,
        coveredCollisionCells = coveredCollisionCells.Count,
        stationInteractionFootprints = stationInteractionCounts,
        expeditionExitApproaches,
        minimumStationInteractionFootprints = stationInteractionCounts.Values.Min(),
        reachablePerimeterFootprints = reachableBoundary.Length,
        passed = true
    }));
    return 0;
}
catch (Exception exception)
{
    Console.Error.WriteLine(exception);
    return 1;
}
