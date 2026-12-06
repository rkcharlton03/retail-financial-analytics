(FilePath as text, Ticker as text) as table =>
let
    Source = Json.Document(File.Contents(FilePath)),
    Metrics = Table.RenameColumns(Record.ToTable(Source[facts][#"us-gaap"]), {{"Name", "Metric"}}),
    Metadata = Table.ExpandRecordColumn(Metrics, "Value", {"label", "description", "units"}),
    UnitTables = Table.TransformColumns(Metadata, {{"units", each Record.ToTable(_), type table}}),
    Units = Table.ExpandTableColumn(UnitTables, "units", {"Name", "Value"}, {"Unit", "Observations"}),
    Rows = Table.ExpandListColumn(Units, "Observations"),
    Fields = {"start", "end", "val", "accn", "fy", "fp", "form", "filed", "frame"},
    Normalized = Table.TransformColumns(Rows, {{"Observations", each Record.SelectFields(_, Fields, MissingField.UseNull), type record}}),
    Expanded = Table.ExpandRecordColumn(Normalized, "Observations", Fields, Fields),
    Typed = Table.TransformColumnTypes(Expanded, {{"Metric", type text}, {"label", type text}, {"description", type text}, {"Unit", type text}, {"start", type date}, {"end", type date}, {"val", type number}, {"accn", type text}, {"fy", Int64.Type}, {"fp", type text}, {"form", type text}, {"filed", type date}, {"frame", type text}}, "en-US"),
    WithTicker = Table.AddColumn(Typed, "Ticker", each Ticker, type text),
    Result = Table.ReorderColumns(WithTicker, {"Ticker", "Metric", "label", "description", "Unit", "start", "end", "val", "accn", "fy", "fp", "form", "filed", "frame"})
in
    Result
