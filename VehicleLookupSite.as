class VehicleLookupSite
{
    string m_name;
    bool m_isAlwaysVehicle;
    uint64 m_address = 0;

    private string m_pattern;
    private uint m_callOffset;

    // Instructions to keep in front of the new call, they set RDX to the vehicle ident
    private string m_prefix;

    private uint m_padding;
    private string m_backup;

    VehicleLookupSite()
    {
    }

    VehicleLookupSite(
        const string &in name,
        const string &in pattern,
        uint callOffset,
        const string &in prefix,
        uint padding,
        bool isAlwaysVehicle)
    {
        m_name = name;
        m_isAlwaysVehicle = isAlwaysVehicle;
        m_pattern = pattern;
        m_callOffset = callOffset;
        m_prefix = prefix;
        m_padding = padding;
    }

    bool Find()
    {
        if (m_address == 0) {
            m_address = Dev::FindPattern(m_pattern);
        }

        return m_address != 0;
    }

    uint64 ReadCallTarget()
    {
        return MachineCode::ReadRelative(m_address + m_callOffset + 1);
    }

    void Apply(uint64 wrapper)
    {
        // mov rax, wrapper, then call rax
        string patch = m_prefix + "48 B8 " + MachineCode::HexUInt64(wrapper) + "FF D0";

        for (uint i = 0; i < m_padding; i++) {
            patch += " 90";
        }

        m_backup = Dev::Patch(m_address, patch);
    }

    void Revert()
    {
        if (m_backup != "") {
            Dev::Patch(m_address, m_backup);
            m_backup = "";
        }
    }
}
