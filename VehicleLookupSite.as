// Call of CGameCtnCatalog::GetArticleFromIdent, the prefix sets RDX to the vehicle ident
class VehicleLookupSite : CallSite
{
    string m_name;
    bool m_isAlwaysVehicle;

    VehicleLookupSite(
        const string &in name,
        const string &in pattern,
        uint callOffset,
        const string &in prefix,
        const string &in suffix,
        bool isAlwaysVehicle)
    {
        super(pattern, callOffset, prefix, suffix);

        m_name = name;
        m_isAlwaysVehicle = isAlwaysVehicle;
    }
}
