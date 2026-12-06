let
    // Optional portable alternative to the existing SQL-backed import.
    // Define ProjectRoot as a text parameter before using this query.
    Root = Text.TrimEnd(ProjectRoot, {"\", "/"}),
    Source = Csv.Document(File.Contents(Root & "\data\processed\retail_financials_annual.csv"), [Delimiter=",", Columns=24, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    NumericFields = List.RemoveItems(Table.ColumnNames(Headers), {"ticker", "Start_Date", "End_Date"}),
    Typed = Table.TransformColumnTypes(Headers, {{"ticker", type text}, {"Start_Date", type date}, {"End_Date", type date}} & List.Transform(NumericFields, each {_, type number}), "en-US"),
    Result = Table.AddColumn(Typed, "Reporting_Year", each Date.Year([End_Date]), Int64.Type)
in
    Result
