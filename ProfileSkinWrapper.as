// Vehicle settings of a profile without any vehicles, only the vehicle list is ever read. With an empty list,
// CGamePlayerProfileChunk_VehiclesSettings::FindVehicleProfileFromItemModel always gives the stock vehicle.
const uint c_emptyProfileOffset = 0x100;
const uint c_profileVehiclesOffset = 0xC8;

// Up to the end of the vehicle list
const uint c_profileSkinWrapperSize = 0x1D8;

class ProfileSkinWrapper
{
    private uint64 m_address = 0;

    uint64 GetEntryPoint()
    {
        return m_address;
    }

    bool Write(uint64 address, uint64 compare)
    {
        // CGamePlayerInfo::GetSkinPackDescForVehicleIdent
        uint64 getSkin = Dev::FindPattern("40 53 48 83 EC 20 48 8B D9 E8 ?? ?? ?? ?? 83 F8 FF 74 20 8B C0 BA 06 00 00 00 48 6B C8 78");

        // CGamePlayerProfileChunk_VehiclesSettings::FindVehicleProfileFromItemModel, up to where it reads the
        // archetype, so that the offsets used below are checked as well
        uint64 findVehicle = Dev::FindPattern("48 89 5C 24 08 48 89 74 24 10 57 48 83 EC 30 49 C7 00 FF FF FF FF 49 8B D8 41 C7 40 08 FF FF FF FF 48 8B FA 48 8B F1 48 85 D2 75 15 B8 FF FF FF FF 48 8B 5C 24 40 48 8B 74 24 48 48 83 C4 30 5F C3 48 83 C2 28 48 8D 4C 24 20 E8 ?? ?? ?? ?? 48 8B D3 8B 08 89 0B 8B 48 04 89 4B 04 48 8D 8E C8 00 00 00 8B 40 08 89 43 08 E8 ?? ?? ?? ?? 83 F8 FF 75 42 83 BF 90 02 00 00 00 74 39 48 8B 97 98 01 00 00");

        // CGameItemModel::GetDefaultSkinPackDesc
        uint64 getDefaultSkin = Dev::FindPattern("40 57 48 83 EC 40 48 8D B9 D8 00 00 00 48 8B 07 48 85 C0 0F 85");

        if (getSkin == 0 || findVehicle == 0 || getDefaultSkin == 0) {
            warn("The Profile skin fix wasn't applied, because the game code for vehicle skins wasn't found. Check for a newer version of the plugin.");
            return false;
        }

        m_address = address;

        uint64 emptyProfile = m_address + c_emptyProfileOffset;

        Dev::Write(emptyProfile + c_profileVehiclesOffset, uint64(0));
        Dev::Write(emptyProfile + c_profileVehiclesOffset + 0x08, uint64(0));

        // In:  rcx, rdx, r8 = arguments of compare (skin name, "Profile"), rsi = CGameItemModel* or null,
        //      rdi = CSystemPackDesc* skin, [rbp+57h] = CGamePlayerInfo*
        // Out: rdi = skin to use, or null to let the game decide, r14d = 1 if the skin isn't "Profile"
        string code = "";
        code += "48 83 EC 38 ";                                           // 00 sub rsp, 38h
        code += "48 B8 " + MachineCode::HexUInt64(compare);               // 04 mov rax, CFastStringInt::Compare
        code += "FF D0 ";                                                 // 0E call rax
        code += "41 BE 01 00 00 00 ";                                     // 10 mov r14d, 1
        code += "85 C0 ";                                                 // 16 test eax, eax
        code += "0F 85 82 00 00 00 ";                                     // 18 jnz done (another skin)
        code += "45 33 F6 ";                                              // 1E xor r14d, r14d
        code += "33 FF ";                                                 // 21 xor edi, edi
        code += "48 85 F6 ";                                              // 23 test rsi, rsi
        code += "74 78 ";                                                 // 26 jz done (default vehicle of the map)
        code += "48 8B 4D 57 ";                                           // 28 mov rcx, [rbp+57h]
        code += "48 85 C9 ";                                              // 2C test rcx, rcx
        code += "74 6F ";                                                 // 2F jz done
        code += "48 8D 56 28 ";                                           // 31 lea rdx, [rsi+28h] (ident of the item)
        code += "48 B8 " + MachineCode::HexUInt64(getSkin);               // 35 mov rax, GetSkinPackDescForVehicleIdent
        code += "FF D0 ";                                                 // 3F call rax
        code += "48 85 C0 ";                                              // 41 test rax, rax
        code += "75 5A ";                                                 // 44 jnz done (the game finds it too)
        code += "48 B9 " + MachineCode::HexUInt64(emptyProfile);          // 46 mov rcx, emptyProfile
        code += "48 8B D6 ";                                              // 50 mov rdx, rsi
        code += "4C 8D 44 24 20 ";                                        // 53 lea r8, [rsp+20h] (ident of the stock vehicle)
        code += "48 B8 " + MachineCode::HexUInt64(findVehicle);           // 58 mov rax, FindVehicleProfileFromItemModel
        code += "FF D0 ";                                                 // 62 call rax
        code += "48 8B 4D 57 ";                                           // 64 mov rcx, [rbp+57h]
        code += "48 8D 54 24 20 ";                                        // 68 lea rdx, [rsp+20h]
        code += "48 B8 " + MachineCode::HexUInt64(getSkin);               // 6D mov rax, GetSkinPackDescForVehicleIdent
        code += "FF D0 ";                                                 // 77 call rax
        code += "48 8B F8 ";                                              // 79 mov rdi, rax
        code += "48 85 C0 ";                                              // 7C test rax, rax
        code += "74 1F ";                                                 // 7F jz done
        code += "48 8B 8E 98 01 00 00 ";                                  // 81 mov rcx, [rsi+198h] (archetype)
        code += "48 85 C9 ";                                              // 88 test rcx, rcx
        code += "74 13 ";                                                 // 8B jz done
        code += "48 B8 " + MachineCode::HexUInt64(getDefaultSkin);        // 8D mov rax, GetDefaultSkinPackDesc
        code += "FF D0 ";                                                 // 97 call rax
        code += "48 3B C7 ";                                              // 99 cmp rax, rdi
        code += "75 02 ";                                                 // 9C jne done
        code += "33 FF ";                                                 // 9E xor edi, edi (nothing picked, keep the default skin of the item)
        code += "48 83 C4 38 ";                                           // A0 done: add rsp, 38h
        code += "C3 ";                                                    // A4 ret

        Dev::Patch(m_address, code);

        if (Dev::ReadUInt8(m_address) != 0x48 || Dev::ReadUInt8(m_address + 0xA4) != 0xC3) {
            warn("The Profile skin fix wasn't applied, because its code couldn't be written. Restart the game and try again.");
            return false;
        }

        return true;
    }
}
