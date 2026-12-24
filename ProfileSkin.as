// ItemList_AddWithSkin(ModelName, "Profile") should show the skin that the player picked for the vehicle in
// the profile. Profiles keep skins under the stock vehicle, such as CanyonCar by Nadeo, but the game looks for
// the exact item, such as Vehicles\CanyonCar.Item.Gbx by its author. It finds nothing and shows the default skin.
//
// Vehicle items know which stock vehicle they are made from (their archetype), and the game already uses that
// to find other vehicle settings in the profile. The wrapper does the same for the skin.
//
// Only the "Profile" case of InternalPlayerVisEntModelQuery is patched, so that vehicles added with
// ItemList_Add keep their default skin.

CallSite@ g_profileCheckSite = CallSite(
    // movaps [rbp-59h], xmm0 / call CFastStringInt::Compare / test eax, eax / jnz other / mov edi, ebx /
    // mov r14d, ebx / jmp next / other: mov r14d, 1 / next: test rsi, rsi / jz
    "0F 29 45 A7 E8 ?? ?? ?? ?? 85 C0 75 07 8B FB 44 8B F3 EB 06 41 BE 01 00 00 00 48 85 F6 74 2C",
    4,
    "0F 29 45 A7 ", // movaps [rbp-59h], xmm0
    "EB 08 90 90 "); // jmp next / nop / nop, because the wrapper also sets rdi and r14

ProfileSkinWrapper g_profileSkinWrapper;
bool g_isProfileSkinApplied = false;

void ApplyProfileSkin(uint64 address)
{
    if (!g_profileCheckSite.Find()) {
        warn("The Profile skin fix wasn't applied, because the game code for profile skins wasn't found. Check for a newer version of the plugin.");
        return;
    }

    if (!g_profileSkinWrapper.Write(address, g_profileCheckSite.ReadCallTarget())) {
        return;
    }

    g_profileCheckSite.Apply(g_profileSkinWrapper.GetEntryPoint());

    g_isProfileSkinApplied = true;

    print("Profile skin fix applied.");
}

void RevertProfileSkin()
{
    if (!g_isProfileSkinApplied) {
        return;
    }

    g_profileCheckSite.Revert();

    g_isProfileSkinApplied = false;

    print("Profile skin fix reverted.");
}
