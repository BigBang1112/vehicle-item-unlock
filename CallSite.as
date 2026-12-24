// Place in the game code where a call is replaced with a call of a wrapper
class CallSite
{
    private uint64 m_address = 0;
    private string m_pattern;
    private uint m_callOffset;

    // Instructions around the new call. The prefix keeps the ones between the start of the pattern and the call
    // that the wrapper needs, and the suffix fills the rest of the replaced code.
    private string m_prefix;
    private string m_suffix;

    private string m_backup;

    CallSite(const string &in pattern, uint callOffset, const string &in prefix, const string &in suffix)
    {
        m_pattern = pattern;
        m_callOffset = callOffset;
        m_prefix = prefix;
        m_suffix = suffix;
    }

    bool Find()
    {
        if (m_address == 0) {
            m_address = Dev::FindPattern(m_pattern);
        }

        return m_address != 0;
    }

    uint64 GetAddress()
    {
        return m_address;
    }

    uint64 ReadCallTarget()
    {
        return MachineCode::ReadRelative(m_address + m_callOffset + 1);
    }

    void Apply(uint64 wrapper)
    {
        // mov rax, wrapper, then call rax
        m_backup = Dev::Patch(m_address, m_prefix + "48 B8 " + MachineCode::HexUInt64(wrapper) + "FF D0 " + m_suffix);
    }

    void Revert()
    {
        if (m_backup != "") {
            Dev::Patch(m_address, m_backup);
            m_backup = "";
        }
    }
}
