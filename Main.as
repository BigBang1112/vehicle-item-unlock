// Everything that the plugin writes, the item unlock wrapper and then the profile skin wrapper. It has to stay
// a single block, because Dev::Free can release the wrong one when there are more of them, which crashes
// the game.
const uint c_profileSkinOffset = 0x500;
uint64 g_memory = 0;

void ApplyPatches()
{
#if MANIA64
    if (g_memory != 0) {
        return;
    }

    g_memory = Dev::Allocate(c_profileSkinOffset + c_profileSkinWrapperSize, true);

    if (g_memory == 0) {
        warn("Vehicle Item Unlock wasn't applied, because memory couldn't be allocated. Restart the game and try again.");
        return;
    }

    // One can work without the other
    ApplyItemUnlock(g_memory);
    ApplyProfileSkin(g_memory + c_profileSkinOffset);

    if (!g_isItemUnlockApplied && !g_isProfileSkinApplied) {
        FreeMemory();
    }
#else
    warn("Vehicle Item Unlock only works in the 64-bit version of the game. Start that version to use it.");
#endif
}

void RevertPatches()
{
    RevertProfileSkin();
    RevertItemUnlock();
    FreeMemory();
}

// Call only when no patch is applied, the patched game code jumps into this memory
void FreeMemory()
{
    if (g_memory != 0) {
        Dev::Free(g_memory);
        g_memory = 0;
    }
}

void Main()
{
    ApplyPatches();
}

void OnEnabled()
{
    ApplyPatches();
}

void OnDisabled()
{
    RevertPatches();
}

void OnDestroyed()
{
    RevertPatches();
}
