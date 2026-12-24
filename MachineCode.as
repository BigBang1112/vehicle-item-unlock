namespace MachineCode
{
    string HexUInt64(uint64 value)
    {
        string hex = "";

        for (uint i = 0; i < 8; i++) {
            hex += Text::Format("%02X ", uint((value >> (i * 8)) & 0xFF));
        }

        return hex;
    }

    // Address used by an instruction which ends with a relative offset, such as CALL
    uint64 ReadRelative(uint64 offset)
    {
        return offset + 4 + uint64(int64(Dev::ReadInt32(offset)));
    }
}
