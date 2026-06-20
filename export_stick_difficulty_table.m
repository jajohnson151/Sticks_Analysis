function outputFile = export_stick_difficulty_table(T, filename, args)
% export_stick_difficulty_table - Write a difficulty table to XLSX or CSV.
%
% Example:
%   results = run_stick_experiment_mex(1000);
%   T = summarize_stick_difficulty(results);
%   export_stick_difficulty_table(T, "stick_difficulty.xlsx");

arguments
    T table
    filename(1,1) string = "stick_difficulty_" + string(datetime("now", Format="yyyyMMdd_HHmmss")) + ".xlsx"
    args.IncludeGroupSheets(1,1) logical = true
    args.OpenFile(1,1) logical = false
end % arguments

[folder, baseName, extension] = fileparts(filename);
if extension == ""
    extension = ".xlsx";
    filename = fullfile(folder, baseName + extension);
end

if folder ~= "" && ~exist(folder, "dir")
    mkdir(folder);
end

switch lower(extension)
    case ".xlsx"
        writeXlsx(T, filename, args.IncludeGroupSheets);
    case ".csv"
        writetable(T, filename);
    otherwise
        error("export_stick_difficulty_table:UnsupportedExtension", ...
            "Use a .xlsx or .csv filename.");
end

outputFile = filename;

if args.OpenFile
    open(outputFile);
end

end % function export_stick_difficulty_table

function writeXlsx(T, filename, includeGroupSheets)
if exist(filename, "file")
    delete(filename);
end

mainSheet = "All Sticks";
writetable(T, filename, Sheet=mainSheet);

if includeGroupSheets && any(strcmp(T.Properties.VariableNames, "DifficultyGroup"))
    groupNames = unique(string(T.DifficultyGroup), "stable");
    for groupIdx = 1:numel(groupNames)
        groupName = groupNames(groupIdx);
        sheetName = validSheetName(groupName);
        groupRows = string(T.DifficultyGroup) == groupName;
        writetable(T(groupRows, :), filename, Sheet=sheetName);
    end
end

formatXlsxIfPossible(filename);

end % function writeXlsx

function sheetName = validSheetName(name)
sheetName = regexprep(string(name), "[:\\/\?\*\[\]]", "_");
if strlength(sheetName) == 0
    sheetName = "Sheet";
end
sheetName = extractBefore(sheetName + blanks(31), 32);
sheetName = strtrim(sheetName);
end % function validSheetName

function formatXlsxIfPossible(filename)
if ~ispc
    return
end

try
    excel = actxserver("Excel.Application");
    cleanup = onCleanup(@() quitExcel(excel));
    workbook = excel.Workbooks.Open(char(filename));
    
    for sheetIdx = 1:workbook.Worksheets.Count
        sheet = workbook.Worksheets.Item(sheetIdx);
        sheet.Activate;
        usedRange = sheet.UsedRange;
        usedRange.Columns.AutoFit;
        usedRange.Rows.Item(1).Font.Bold = true;
        usedRange.Rows.Item(1).Interior.ColorIndex = 15;
        usedRange.AutoFilter;
        sheet.Application.ActiveWindow.SplitRow = 1;
        sheet.Application.ActiveWindow.FreezePanes = true;
    end
    
    workbook.Save;
    workbook.Close(false);
catch err
    warning("export_stick_difficulty_table:ExcelFormattingSkipped", ...
        "Wrote XLSX, but skipped Excel formatting: %s", err.message);
end

end % function formatXlsxIfPossible

function quitExcel(excel)
try
    excel.Quit;
catch
end
end % function quitExcel
