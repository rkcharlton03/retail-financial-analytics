let
    // ProjectRoot is a user-defined text parameter pointing to the repository root.
    Root = Text.TrimEnd(ProjectRoot, {"\", "/"}),
    Tickers = {"COST", "TGT", "WMT"},
    Tables = List.Transform(Tickers, each ExtractCompanyFacts(Root & "\data\raw\" & _ & "_CompanyFacts.json", _)),
    Combined = Table.Combine(Tables)
in
    Combined
