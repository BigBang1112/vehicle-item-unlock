// Also written in the code of WriteFileLookup
const uint c_maxLoadedVehicles = 64;

// Parts of the allocated memory, which starts with the wrapper. It has to stay a single block, because
// Dev::Free can release the wrong one when there are more of them, which crashes the game.
const uint c_fileLookupOffset = 0x100;

// 00h CFastStringInt name, 10h SScope scope, 20h amount of opened items, 28h their articles
const uint c_filesOffset = 0x200;

class VehicleWrapper
{
    private uint64 m_address = 0;

    bool Write(uint64 getArticle, uint64 catalog)
    {
        m_address = Dev::Allocate(c_filesOffset + 0x28 + c_maxLoadedVehicles * 8, true);

        if (m_address == 0) {
            warn("Vehicle Item Unlock wasn't applied, because memory couldn't be allocated. Restart the game and try again.");
            return false;
        }

        if (!WriteFileLookup()) {
            return false;
        }

        uint64 fileLookup = m_address + c_fileLookupOffset;

        // CGameCtnArticle* Wrapper(rdx = SGameItemScopedIdent* ident, r8d = class id)
        string code = "";
        code += "41 B8 00 20 00 2E ";                                     // 00 mov r8d, 2E002000h (CGameItemModel)
        code += "48 83 EC 48 ";                                           // 06 sub rsp, 48h
        code += "48 89 54 24 40 ";                                        // 0A mov [rsp+40h], rdx
        code += "44 89 44 24 2C ";                                        // 0F mov [rsp+2Ch], r8d
        code += "48 B8 " + MachineCode::HexUInt64(catalog);               // 14 mov rax, catalog
        code += "48 8B 08 ";                                              // 1E mov rcx, [rax]
        code += "48 B8 " + MachineCode::HexUInt64(getArticle);            // 21 mov rax, getArticle
        code += "FF D0 ";                                                 // 2B call rax
        code += "48 85 C0 ";                                              // 2D test rax, rax
        code += "75 1B ";                                                 // 30 jnz done
        code += "81 7C 24 2C 00 20 00 2E ";                               // 32 cmp dword [rsp+2Ch], 2E002000h
        code += "75 11 ";                                                 // 3A jne done
        code += "48 8B 4C 24 40 ";                                        // 3C mov rcx, [rsp+40h]
        code += "48 B8 " + MachineCode::HexUInt64(fileLookup);            // 41 mov rax, file lookup
        code += "FF D0 ";                                                 // 4B call rax
        code += "48 83 C4 48 ";                                           // 4D done: add rsp, 48h
        code += "C3 ";                                                    // 51 ret

        Dev::Patch(m_address, code);

        if (Dev::ReadUInt8(m_address) != 0x41 || Dev::ReadUInt8(m_address + 0x51) != 0xC3) {
            warn("Vehicle Item Unlock wasn't applied, because its code couldn't be written. Restart the game and try again.");
            return false;
        }

        return true;
    }

    // The first instruction of the wrapper sets the class, skip it if the game does it already
    uint64 GetEntryPoint(bool isAlwaysVehicle)
    {
        return isAlwaysVehicle ? m_address : m_address + 6;
    }

    // The opened articles are left alone, because loaded vehicles still point to them
    void Free()
    {
        if (m_address != 0) {
            Dev::Free(m_address);
            m_address = 0;
        }
    }

    private bool WriteFileLookup()
    {
        // CGameCtnCatalog::Hack_FindArticleIdentWithSameShortName, uses an empty CFastStringInt and GetName
        uint64 nameSite = Dev::FindPattern("48 8D 05 ?? ?? ?? ?? 49 89 43 90 45 89 73 98 49 89 43 A0 45 89 73 A8 49 89 43 C8 45 89 73 D0 45 33 C0 49 8D 53 90 49 8B CD E8");

        // CGameManiaPlanet::LoadItemModelFromName, the part used by game modes
        uint64 fileSite = Dev::FindPattern("41 8D 51 19 E8 ?? ?? ?? ?? 48 8B 8C 24 90 00 00 00 4D 8B C4 48 8B D0 E8");

        // CGameCtnCatalog::AddArticleFromFid
        uint64 buildSite = Dev::FindPattern("33 D2 48 8B CF E8 ?? ?? ?? ?? 8B 4C 24 70 45 33 C9 89 4C 24 20 44 8B C5 49 8B CE 48 8B D0 48 8B D8 E8");

        // CGameCtnCatalog::AddArticle
        uint64 typeSite = Dev::FindPattern("48 8B F0 48 85 C0 75 27 48 8B CF E8 ?? ?? ?? ?? 85 C0 0F 85 ?? ?? ?? ?? 48 8B CF E8");

        if (nameSite == 0 || fileSite == 0 || buildSite == 0 || typeSite == 0) {
            warn("Vehicle Item Unlock wasn't applied, because the game code for opening items wasn't found. Check for a newer version of the plugin.");
            return false;
        }

        uint64 emptyName = MachineCode::ReadRelative(nameSite + 3);
        uint64 getName = MachineCode::ReadRelative(nameSite + 42);
        uint64 findFid = MachineCode::ReadRelative(fileSite + 5);
        uint64 buildArticle = MachineCode::ReadRelative(buildSite + 6);
        uint64 isItem = MachineCode::ReadRelative(typeSite + 28);

        uint64 fileLookup = m_address + c_fileLookupOffset;
        uint64 files = m_address + c_filesOffset;

        Dev::Write(files, emptyName);
        Dev::Write(files + 0x08, uint64(0));
        Dev::Write(files + 0x10, uint64(0));
        Dev::Write(files + 0x18, uint64(7)); // Everything the current title can see
        Dev::Write(files + 0x20, uint64(0));

        // CGameCtnArticle* FileLookup(rcx = SGameItemScopedIdent* ident)
        string code = "";
        code += "53 ";                                                    // 00 push rbx
        code += "56 ";                                                    // 01 push rsi
        code += "48 83 EC 48 ";                                           // 02 sub rsp, 48h
        code += "83 39 FF ";                                              // 06 cmp dword [rcx], -1
        code += "0F 84 AC 00 00 00 ";                                     // 09 je none
        code += "48 BB " + MachineCode::HexUInt64(files);                 // 0F mov rbx, files
        code += "48 8B D3 ";                                              // 19 mov rdx, rbx
        code += "45 33 C0 ";                                              // 1C xor r8d, r8d
        code += "48 B8 " + MachineCode::HexUInt64(getName);               // 1F mov rax, CMwId::GetName
        code += "FF D0 ";                                                 // 29 call rax
        code += "48 8B 03 ";                                              // 2B mov rax, [rbx]
        code += "48 89 44 24 20 ";                                        // 2E mov [rsp+20h], rax (name)
        code += "8B 43 08 ";                                              // 33 mov eax, [rbx+8]
        code += "48 89 44 24 28 ";                                        // 36 mov [rsp+28h], rax (length)
        code += "48 8D 4B 10 ";                                           // 3B lea rcx, [rbx+10h] (scope)
        code += "BA 19 00 00 00 ";                                        // 3F mov edx, 19h (Items folder)
        code += "4C 8D 44 24 20 ";                                        // 44 lea r8, [rsp+20h]
        code += "45 33 C9 ";                                              // 49 xor r9d, r9d
        code += "48 B8 " + MachineCode::HexUInt64(findFid);               // 4C mov rax, SCtx::FindFidFromRelativeName
        code += "FF D0 ";                                                 // 56 call rax
        code += "48 85 C0 ";                                              // 58 test rax, rax
        code += "74 60 ";                                                 // 5B jz done
        code += "8B 4B 20 ";                                              // 5D mov ecx, [rbx+20h]
        code += "85 C9 ";                                                 // 60 next: test ecx, ecx
        code += "74 0F ";                                                 // 62 jz build
        code += "FF C9 ";                                                 // 64 dec ecx
        code += "48 8B 74 CB 28 ";                                        // 66 mov rsi, [rbx+rcx*8+28h]
        code += "48 39 46 18 ";                                           // 6B cmp [rsi+18h], rax (file of the article)
        code += "75 EF ";                                                 // 6F jne next
        code += "EB 2D ";                                                 // 71 jmp check
        code += "83 7B 20 40 ";                                           // 73 build: cmp dword [rbx+20h], 64
        code += "73 42 ";                                                 // 77 jae none
        code += "48 8B C8 ";                                              // 79 mov rcx, rax
        code += "33 D2 ";                                                 // 7C xor edx, edx
        code += "48 B8 " + MachineCode::HexUInt64(buildArticle);          // 7E mov rax, CGameCtnArticle::BuildFromFid
        code += "FF D0 ";                                                 // 88 call rax
        code += "48 85 C0 ";                                              // 8A test rax, rax
        code += "74 2E ";                                                 // 8D jz done
        code += "48 8B F0 ";                                              // 8F mov rsi, rax
        code += "FF 40 10 ";                                              // 92 inc dword [rax+10h] (reference count)
        code += "8B 4B 20 ";                                              // 95 mov ecx, [rbx+20h]
        code += "48 89 44 CB 28 ";                                        // 98 mov [rbx+rcx*8+28h], rax
        code += "FF 43 20 ";                                              // 9D inc dword [rbx+20h]
        code += "48 8B CE ";                                              // A0 check: mov rcx, rsi
        code += "48 B8 " + MachineCode::HexUInt64(isItem);                // A3 mov rax, CollectorIsItem (also reads the item type)
        code += "FF D0 ";                                                 // AD call rax
        code += "48 8B C6 ";                                              // AF mov rax, rsi
        code += "83 BE 08 01 00 00 04 ";                                  // B2 cmp dword [rsi+108h], 4 (vehicle)
        code += "74 02 ";                                                 // B9 je done
        code += "33 C0 ";                                                 // BB none: xor eax, eax
        code += "48 83 C4 48 ";                                           // BD done: add rsp, 48h
        code += "5E ";                                                    // C1 pop rsi
        code += "5B ";                                                    // C2 pop rbx
        code += "C3 ";                                                    // C3 ret

        Dev::Patch(fileLookup, code);

        if (Dev::ReadUInt8(fileLookup) != 0x53 || Dev::ReadUInt8(fileLookup + 0xC3) != 0xC3) {
            warn("Vehicle Item Unlock wasn't applied, because its code couldn't be written. Restart the game and try again.");
            return false;
        }

        return true;
    }
}
