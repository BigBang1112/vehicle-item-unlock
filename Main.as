// Every item belongs to the environment it was saved in, and a title only lists items from environments it
// has. A vehicle saved in Canyon is missing in TMStadium, even though its file is there. The game then:
//  - refuses to open replays with it ("You don't have the model '...'"),
//  - shows ghosts with the default vehicle of the map,
//  - refuses to load maps that use it.
//
// Game modes can use it, because CGameManiaPlanet::LoadItemModelFromName opens the file by its name. Ghosts,
// replays, and maps only call CGameCtnCatalog::GetArticleFromIdent, which returns null. These calls are
// redirected to a wrapper, which opens the file as well.
//
// GetArticleFromIdent itself is not patched, because the map editor uses the null result to know which items
// to embed into the map.

array<VehicleLookupSite@> g_sites;
VehicleWrapper g_wrapper;
bool g_isApplied = false;

void ApplyPatch()
{
#if MANIA64
    if (g_isApplied) {
        return;
    }

    if (g_sites.Length == 0) {
        AddLookupSites();
    }

    uint64 getArticle = 0;

    for (uint i = 0; i < g_sites.Length; i++) {
        VehicleLookupSite@ site = g_sites[i];

        if (!site.Find()) {
            warn("Vehicle Item Unlock wasn't applied, because the game code for \"" + site.m_name + "\" wasn't found. Check for a newer version of the plugin.");
            return;
        }

        uint64 target = site.ReadCallTarget();

        if (getArticle != 0 && target != getArticle) {
            warn("Vehicle Item Unlock wasn't applied, because the game code for \"" + site.m_name + "\" calls an unexpected function. Check for a newer version of the plugin.");
            return;
        }

        getArticle = target;
    }

    // The last pattern has mov rcx, [catalog] at 4 bytes, with the offset at 7 bytes
    uint64 catalog = MachineCode::ReadRelative(g_sites[g_sites.Length - 1].m_address + 7);

    if (!g_wrapper.Write(getArticle, catalog)) {
        g_wrapper.Free();
        return;
    }

    for (uint i = 0; i < g_sites.Length; i++) {
        g_sites[i].Apply(g_wrapper.GetEntryPoint(g_sites[i].m_isAlwaysVehicle));
    }

    g_isApplied = true;

    print("Vehicle Item Unlock applied.");
#else
    warn("Vehicle Item Unlock only works in the 64-bit version of the game. Start that version to use it.");
#endif
}

void RevertPatch()
{
    if (!g_isApplied) {
        return;
    }

    for (uint i = 0; i < g_sites.Length; i++) {
        g_sites[i].Revert();
    }

    g_wrapper.Free();
    g_isApplied = false;

    print("Vehicle Item Unlock reverted.");
}

void AddLookupSites()
{
    // CGameCtnApp::CheckReplay, each ghost of the replay
    g_sites.InsertLast(VehicleLookupSite(
        "replay ghosts",
        "41 B8 00 20 00 2E 49 8B D7 49 8B 4D 28 E8 ?? ?? ?? ?? 48 85 C0 74 11 FF C3",
        13,
        "49 8B D7 ", // mov rdx, r15
        3,
        true));

    // CGameManiaPlanet::LoadPlayerItemModel, requested vehicle
    g_sites.InsertLast(VehicleLookupSite(
        "vehicle model",
        "41 B8 00 20 00 2E 48 8B 49 28 E8 ?? ?? ?? ?? 48 89 06 33 FF 48 85 C0",
        10,
        "", // rdx is still the function argument
        3,
        true));

    // CGameManiaPlanet::LoadPlayerItemModel, default vehicle of the map
    g_sites.InsertLast(VehicleLookupSite(
        "default vehicle model",
        "41 B8 00 20 00 2E 48 8D 54 24 28 49 8B 4E 28 E8 ?? ?? ?? ?? 48 89 06 48 85 C0 75 78",
        15,
        "48 8D 54 24 28 ", // lea rdx, [rsp+28h]
        3,
        true));

    // CGameCtnApp::CheckCollectorsAvailability, default vehicle of the map
    g_sites.InsertLast(VehicleLookupSite(
        "map default vehicle",
        "41 B8 00 20 00 2E 48 8D 55 40 48 8B 4B 28 E8 ?? ?? ?? ?? 48 85 C0 0F 85",
        14,
        "48 8D 55 40 ", // lea rdx, [rbp+40h]
        3,
        true));

    // CGameCtnChallenge_CheckCollectorsAvailability, decoration, vehicle and blocks of the map
    g_sites.InsertLast(VehicleLookupSite(
        "map resources",
        "48 8D 55 CF 48 8B 0D ?? ?? ?? ?? E8 ?? ?? ?? ?? 48 8B C8 48 85 C0 74 2C 48 8B 80 F0 00 00 00",
        11,
        "48 8D 55 CF ", // lea rdx, [rbp-31h]
        0,
        false));
}

void Main()
{
    ApplyPatch();
}

void OnEnabled()
{
    ApplyPatch();
}

void OnDisabled()
{
    RevertPatch();
}

void OnDestroyed()
{
    RevertPatch();
}
