//
//  Writer.swift
//  ImportUsebio
//
//  Created by Marc Shearer on 08/02/2023.
//

import libxlsxwriter
import SwiftUI

enum CellType {
    case string
    case integer
    case float
    case date
    case numeric
    case stringFormula
    case integerFormula
    case floatFormula
    case numericFormula
    case dateFormula
    case url
    
    var isFormula: Bool {
        return self == .stringFormula || self == .integerFormula || self == .floatFormula || self == .numericFormula
    }
    
    var isRightJustified: Bool {
        return self == .integer || self == .float || self == .numeric || self == .integerFormula || self == .floatFormula || self == .numericFormula
    }
    
    var forceFormula: CellType {
        switch self {
        case .integer:
            .integerFormula
        case .float:
            .floatFormula
        case .numeric:
            .numericFormula
        case .date:
            .dateFormula
        default:
            .stringFormula
        }
    }
}

enum DataTable {
    case bankAccount
    case statement
    case line
    case allocation
    case transType
    case expenseCode
    case expenseSection
}

enum ColumnId {
    case bankAccount
    case statement
    case statementDate
    case sequence
    case transDate
    case transType
    case transNotes
    case transPayee
    case text
    case transDrCr
    case transDrAmount
    case transCrAmount
    case transAmount
    case transNetAmount
    case transBalance
    case expenseCode
    case expenseDescription
    case expenseNumber
    case expenseSection
    case allocDrCr
    case allocDrAmount
    case allocCrAmount
    case allocAmount
    case allocNetAmount

    case attachment
    case detail
    case other
}

class Column {
    var id: ColumnId
    var title: String
    var cellType: CellType
    var rowCalculation: ((Int,Int)->String)?
    var dataCalculation: ((Int,Int,ViewModel)->String)?
    var dataTable: DataTable? = nil
    var dataColumn: String? = nil
    var format: UnsafeMutablePointer<lxw_format>?
    var width: Float?
    var roundNumber: Int?
    var sortedDynamic: Bool = false
    var total: Bool = false
    
    init(id: ColumnId = .other, title: String, cellType: CellType = .string, rowCalculation: ((Int,Int)->String)? = nil, dataCalculation: ((Int,Int,ViewModel)->String)? = nil, dataTable: DataTable? = nil, dataColumn: String? = nil, format: UnsafeMutablePointer<lxw_format>? = nil, width: Float? = nil, roundNumber: Int? = nil, sortedDynamic: Bool = false, total: Bool = false) {
        self.id = id
        self.title = title
        self.cellType = cellType
        self.rowCalculation = rowCalculation
        self.dataCalculation = dataCalculation
        self.dataTable = dataTable
        self.dataColumn = dataColumn
        self.format = format
        self.width = width
        self.roundNumber = roundNumber
        self.sortedDynamic = sortedDynamic
        self.total = total
    }
}

let allStatements = "All Statements"

class Write {
    
    class func statements(_ statements: [Statement]) {
        FileSystem.saveFile(title: "Generated Workbook Name", prompt: "Save", filename: "Club Treasurer Test.xlsx") { (url) in
            Utility.mainThread {
                let success = overwriteStatementExcel(url: url, statements: statements)
                if success {
                    MessageBox.shared.show("Workbook successfully created\n\nWould you like to open it now?", cancelText: "Don't Open", okText: "Open", okAction: {
                            NSWorkspace.shared.open(url)
                    })
                } else {
                    MessageBox.shared.show("Failed to write the workbook")
                }
            }
        }
    }
    
    class func overwriteStatementExcel(url: URL, statements: [Statement]) -> Bool {
        var success = false
        let coordinator = NSFileCoordinator(filePresenter: nil)
            var coordinatorError: NSError?

        coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &coordinatorError) { safeUrl in
            let tempUrl = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("xlsx")
            let writer = Writer(statements: statements)
            success = writer.write(as: tempUrl.path, targetFilename: safeUrl.relativePath)
            if success {
                do {
                    _ = try FileManager.default.replaceItemAt(safeUrl, withItemAt: tempUrl)
                } catch {
                    success = false
                }
            }
        }
        return success
    }
}

class Writer: WriterBase {
    var statements: [Statement]
    var summary: SummaryWriter!
    var data: DataWriter!
    var statementList: StatementListWriter!
    var statementDetails: [StatementDetailWriter] = []
    var filename: String!
    var unallocatedExpenseSection: ExpenseSection!
    var unallocatedExpenseCode: ExpenseCode!
    
    init(statements: [Statement]) {
        self.statements = statements
        super.init()
        summary = SummaryWriter(writer: self)
        data = DataWriter(writer: self)
        statementList = StatementListWriter(writer: self)
        // Create tabs in statement sequence order within bank sequence order
        var lastBankAccountId: UUID? = nil
        var sequence = 0
        for statement in statements.sorted(by: {Statement.sortOrder($0,$1)}) {
            if statement.bankAccount!.id != lastBankAccountId {
                sequence += 1
                lastBankAccountId = statement.bankAccount!.id
            }
            statementDetails.append(StatementDetailWriter(writer: self, statement: statement, bankSequence: sequence))
        }
        // Now update the names to be unique
        var lastName:String? = nil
        var lastCount = 1
        for statementDetail in statementDetails.sorted(by: {Statement.dateSortOrder($0.statement,$1.statement)}) {
            var name = statementDetail.statement.statementDate.toString(format: "MMM YYYY")
            if name == lastName {
                lastCount += 1
                name += " (\(lastCount))"
            } else {
                lastName = name
                lastCount = 1
            }
            statementDetail.set(name: name)
        }
        unallocatedExpenseSection = ExpenseSection(code: "Unalloc", desc: "Unallocated", sequence: Int(Int16.max))
        unallocatedExpenseCode = ExpenseCode(code: "Unalloc", desc: "Unallocated", expenseSection: unallocatedExpenseSection, export: 999999, sequence: Int(Int16.max))
    }
    
    func write(as temporaryFilename: String, targetFilename: String) -> Bool {
        // Create workbook
        self.filename = targetFilename
        self.workbook = workbook_new(temporaryFilename)
        setupFormats()
        // Create worksheets
        summary.prepare(workbook: workbook)
        data.prepare(workbook: workbook)
        statementList.prepare(workbook: workbook)
        for statementDetail in statementDetails {
            statementDetail.prepare(workbook: workbook)
        }
        
        if let vbaProjectPath = Bundle.main.path(forResource: "ClubTreasurer", ofType: "bin") {
            _ = vbaProjectPath.withCString { vbaProjectPath in
                workbook_add_vba_project(workbook, vbaProjectPath)
            }
        }
        
        // Process data
        statementList.write(statements: statements)
        data.write(statements: statements)
        summary.write()
        for statementDetail in statementDetails {
            statementDetail.write()
        }
        
        worksheet_hide(statementList.worksheet)
        
        // Finish up
        let error = workbook_close(workbook)
        return (error == LXW_NO_ERROR)
    }
    
    func titleFormat(_ column: Column) -> UnsafeMutablePointer<lxw_format>? {
        if column.cellType.isRightJustified {
            formatRightBoldUnderline
        } else {
            formatBoldUnderline
        }
    }
}

// MARK: - Summary
    
class SummaryWriter : WriterBase {
    override var name: String { "Summary" }
    
    var expenseDropdownRow = 1
    var expenseDropdownHeadingColumn = 6
    var expenseDropdownColumn = 7
    
    var statementDropdownRow = 1
    var statementDropdownHeadingColumn = 1
    var statementDropdownColumn = 2
    
    var headerRow = 3
    var totalRow = 4
    var dataStartRow = 5
    var dataRow = 5
    
    var summaryStartColumn = 0
    var detailStartColumn = 6
    
    var columns: [Column] = []
    
    init(writer: Writer) {
        super.init(writer: writer)
        self.workbook = workbook
    }
    
    func write() {
        
        columns = [Column(id: .expenseSection, title: "Section", dataTable: .expenseSection, dataColumn: "desc", format: formatBold, width: 16),
                   Column(id: .expenseCode, title: "Expense Code", dataTable: .expenseCode, dataColumn: "code", width: 10),
                   Column(id: .expenseDescription, title: "Expense Description", dataTable: .expenseCode, dataColumn: "desc", width: 25),
                   Column(id: .expenseNumber, title: "Expense Number",cellType: .integer, dataTable: .expenseCode, dataColumn: "export", width: 8),
                   Column(id: .allocNetAmount, title: "Total Net Amount", cellType: .floatFormula, rowCalculation: allocNetAmountCalculation, format: formatZeroFloat, width: 10)]
        
        // Setup data
        var data = MasterData.shared.expenseCodes.sorted(by: { ExpenseCode.sortOrder($0, $1) })
        data.append(writer.unallocatedExpenseCode)
        
        // Setup sheet
        freezePanes(worksheet: worksheet, row: dataRow, column: detailStartColumn)
        
        // Merge expense code dropdown cell with next and put in data validation and an outline
        write(worksheet: worksheet, row: expenseDropdownRow, column: expenseDropdownHeadingColumn, string: "Detail selection:", format: formatBold)
        mergeCells(worksheet: worksheet, row: expenseDropdownRow, column: expenseDropdownColumn, toColumn: expenseDropdownColumn + 1)
        write(worksheet: worksheet, row: expenseDropdownRow, column: expenseDropdownColumn, string: data.first!.desc, format: formatCenteredBoldUnlocked)
        setDataValidation(row: expenseDropdownRow, column: expenseDropdownColumn, formula: "=ExpenseDropdownList")
        setConditionalFormat(worksheet: worksheet, fromRow: expenseDropdownRow, fromColumn: expenseDropdownColumn, toRow: expenseDropdownRow, toColumn: expenseDropdownColumn + 1, formula: "TRUE", format: formatAllThickLines!)
        
        // Set up statement dropdown putting in data validation and an outline
        write(worksheet: worksheet, row: statementDropdownRow, column: statementDropdownHeadingColumn, string: "Statement:", format: formatBold)
        write(worksheet: worksheet, row: statementDropdownRow, column: statementDropdownColumn, string: allStatements, format: formatCenteredBoldUnlocked)
        setDataValidation(row: statementDropdownRow, column: statementDropdownColumn, formula: "=StatementDropdownList")
        setConditionalFormat(worksheet: worksheet, fromRow: statementDropdownRow, fromColumn: statementDropdownColumn, toRow: statementDropdownRow, toColumn: statementDropdownColumn, formula: "TRUE", format: formatAllThickLines!)
        
        // MARK: - Summary area
        
        // Writer summary column headings
        for (index, column) in columns.enumerated() {
            write(worksheet: worksheet, row: headerRow, column: summaryStartColumn + index, string: column.title, format: writer.titleFormat(column))
            if let width = column.width {
                setColumn(worksheet: worksheet, column: index, width: width)
            }
        }
        
        // Write summary data
        var lastSection: ExpenseSection? = nil
        for expenseCode in data {
            let newSection = expenseCode.expenseSection != lastSection
            lastSection = expenseCode.expenseSection
            for (index, column) in columns.enumerated() {
                if let value = getString(column: column, expenseCode: expenseCode) {
                    if column.id != .expenseSection || newSection {
                        write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: summaryStartColumn + index, content: value, format: column.format)
                    }
                } else if let calculation = column.rowCalculation {
                    write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: index, content: calculation(dataRow, index), format: column.format)
                }
            }
            dataRow += 1
        }
        
        // Total row
        for (index, column) in columns.enumerated() {
            if column.id == .expenseSection {
                write(worksheet: worksheet, row: totalRow, column: summaryStartColumn + index, string: "Total", format: formatBold)
            } else if column.id == .allocNetAmount {
                let formula = "=SUM(\(cell(dataStartRow, rowFixed: true, index, columnFixed: true)):\(cell(cell(dataRow - 1, rowFixed: true, index, columnFixed: true))))"
                write(worksheet: worksheet, row: totalRow, column: summaryStartColumn + index, floatFormula: formula, format: formatZeroFloatBold)
            }
        }
        
        // Underline end of section
        let checkUnderlineCell = cell(dataStartRow + 1, summaryStartColumn, columnFixed: true)
        let formula = "=OR(ROW(\(checkUnderlineCell))=\(dataRow + 1),\(checkUnderlineCell)<>\"\")"
        setConditionalFormat(worksheet: worksheet, fromRow: dataStartRow, fromColumn: summaryStartColumn, toRow: dataRow - 1, toColumn: summaryStartColumn + columns.count - 1, formula: formula, stopIfTrue: false, format: formatUnderline!)
        
        // Put a line down the left of the last cell
        setConditionalFormat(worksheet: worksheet, fromRow: headerRow, fromColumn: summaryStartColumn + columns.count, toRow: dataRow - 1, toColumn: columns.count, formula: "TRUE", stopIfTrue: false, format: formatLeftline!)
        
        // Define name for expense dropdown list
        let expenseColumn = summaryStartColumn + findColumn(columns, .expenseDescription)
        workbook_define_name(writer.workbook, "ExpenseDropdownList", "=\(cell(writer: self, dataStartRow, rowFixed: true, expenseColumn, columnFixed: true)):\(cell(writer: self, dataRow - 1, rowFixed: true, expenseColumn, columnFixed: true))")
        
        // MARK: - Detail area
        
        // Setup detail columns
        let dataLookupColumns = [findColumn(writer.data.columns, .statement),
                                 findColumn(writer.data.columns, .transType),
                                 findColumn(writer.data.columns, .transPayee),
                                 findColumn(writer.data.columns, .transNotes),
                                 findColumn(writer.data.columns, .allocNetAmount),
                                 findColumn(writer.data.columns, .attachment),
                                 -findColumn(writer.data.columns, .attachment),
                                 findColumn(writer.data.columns, .text)]
        // Writer detail column headings
        for (index, dataColumn) in dataLookupColumns.enumerated() {
            // Set column - Need to set the format for the entire column - also hide special hyperlink column
            let column = writer.data.columns[abs(dataColumn)]
            setColumn(worksheet: worksheet, column: detailStartColumn + index, width: column.width, hidden: (dataColumn > 0 && column.id == .attachment), format: column.format ?? formatFrom(cellType: column.cellType))
            
            // Set title
            let titleCell = (column.id == .attachment ? "\"Detail\"" : cell(writer: writer.data, writer.data.headerRow, rowFixed: true, abs(dataColumn), columnFixed: true))
            write(cellType: column.cellType.forceFormula, worksheet: worksheet, row: headerRow, column: detailStartColumn + index, content: "=\(titleCell)", format: writer.titleFormat(column))
        }
        
        // Writer detail column values
        for (index, dataColumn) in dataLookupColumns.enumerated() {
            let column = writer.data.columns[abs(dataColumn)]
            
            if dataColumn < 0 {
                // Special column to hyperlink to hidden column
                for rowIndex in 0..<writer.data.maxExpenseCount {
                    let row = dataStartRow + rowIndex
                    let firstColumn = writer.data.columns.firstIndex(where: {$0.id == .expenseCode})!
                    let lastColumn = writer.data.columns.firstIndex(where: {$0.id == .attachment})!
                    let hiddenColumn = dataLookupColumns.firstIndex(where: {$0 > 0 && writer.data.columns[$0].id == .attachment})!
                    let cell = cell(row, detailStartColumn + hiddenColumn, columnFixed: true)
                    let formula = "=IF(\(cell)=\"\",\"\",HYPERLINK(\"#\'\(writer.data.name)'!\"&ADDRESS(\(cell),\(firstColumn + 1))&\":\"&ADDRESS(\(cell),\(lastColumn + 1)),\"View detail\"))"
                    write(cellType: .stringFormula, worksheet: worksheet, row: row, column: detailStartColumn + index, content: formula)
                }
            } else {
                // Other colums including hidden column
                if column.id == .attachment {
                    // Hidden link to attachment
                    let expenseColumn = writer.data.columns.firstIndex(where: {$0.id == .expenseCode})!
                    let formula = "=\(row(id: column.id, column: index, targetColumn: expenseColumn))"
                    write(cellType: .string.forceFormula, worksheet: worksheet, row: dataStartRow, column: detailStartColumn + index, content: formula, dynamic: true)
                } else {
                    let formula = "=\(combinedFilter(target: column.id, row: dataStartRow, column: detailStartColumn + index, lookupRow: expenseDropdownRow, lookupColumn: expenseDropdownColumn, lookupRowFixed: true))"
                    write(cellType: column.cellType.forceFormula, worksheet: worksheet, row: dataStartRow, column: detailStartColumn + index, content: formula, dynamic: true, format: column.format)
                }
            }
        }
        
        // Underline row above header row (thick)
        setConditionalFormat(worksheet: worksheet, fromRow: headerRow - 1, fromColumn: summaryStartColumn, toRow: headerRow - 1, toColumn: detailStartColumn + dataLookupColumns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatThickUnderline!)
        
        // Underline header row (thin)
        setConditionalFormat(worksheet: worksheet, fromRow: headerRow, fromColumn: summaryStartColumn, toRow: headerRow - 1, toColumn: detailStartColumn + dataLookupColumns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatUnderline!)
        
        // Underline total row (thick)
        setConditionalFormat(worksheet: worksheet, fromRow: totalRow, fromColumn: summaryStartColumn, toRow: totalRow, toColumn: detailStartColumn + dataLookupColumns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatThickUnderline!)
        
        // Set selection to dropdown
        setSelection(worksheet: worksheet, row: expenseDropdownRow, column: expenseDropdownColumn)
        
        // Total row
        for (index, dataColumn) in dataLookupColumns.enumerated() {
            let column = writer.data.columns[abs(dataColumn)]
            if column.total {
                let formula = "=SUM(\(arrayRef)(\(cell(dataStartRow, rowFixed: true, detailStartColumn + index))))"
                write(cellType: column.cellType, worksheet: worksheet, row: totalRow, column: detailStartColumn + index, content: formula, dynamic: true, format: formatZeroFloatBold)
            } else if index == 0 {
                write(worksheet: worksheet, row: totalRow, column: detailStartColumn + index, string: "Total", format: formatBold)
            }
        }
        
        // Protect the sheet bar cells formatted with unlock
        protect(worksheet: worksheet)
    }
    
    func allocNetAmountCalculation(row: Int, column: Int) -> String {
        let formula = "=SUM(\(combinedFilter(target: .allocNetAmount, row: row, column: column, lookupRow: row, lookupColumn: summaryStartColumn + findColumn(columns, .expenseDescription), lookupRowFixed: false)))"
        return formula
    }
    
    func row(id: ColumnId, column: Int, targetColumn: Int) -> String {
        "\(combinedFilter(target: id, row: dataStartRow, column: detailStartColumn + column, lookupRow: expenseDropdownRow, lookupColumn: expenseDropdownColumn, lookupRowFixed: true, rowOnly: true, notFound: "\"\""))"
    }
    
    func combinedFilter(target: ColumnId, row: Int, column: Int, lookupRow: Int, lookupColumn: Int, lookupRowFixed: Bool, rowOnly: Bool = false, notFound: String = "0") -> String {
        let expenseFilter = expenseCodeFilter(target: target, lookupRow: lookupRow, lookupColumn: lookupColumn, lookupRowFixed: false, rowOnly: rowOnly)
        let formula = "\(filter)(\(expenseFilter)*\(statementFilter()),\(notFound))"
        return formula
    }
    
    func expenseCodeFilter(target: ColumnId, lookupRow: Int, lookupColumn: Int, lookupRowFixed: Bool, rowOnly: Bool = false) -> String {
        let expenseCodeColumnRef = findColumn(writer.data.columns, .expenseDescription)
        let expenseColumn = cell(writer: writer.data, nil, expenseCodeColumnRef, columnFixed: true) + ":" + cell(nil, expenseCodeColumnRef, columnFixed: true)
        let lookupCell = cell(lookupRow, rowFixed: lookupRowFixed, lookupColumn, columnFixed: true)
        let targetColumnRef = findColumn(writer.data.columns, target)
        let targetColumn = cell(writer: writer.data, nil, targetColumnRef, columnFixed: true) + ":" + cell(nil, targetColumnRef, columnFixed: true)
        var target = ""
        if rowOnly {
            target = "ROW(\(targetColumn))"
        } else {
            target = targetColumn
        }
        let formula = "\(target),(\(expenseColumn)=\(lookupCell))"
        return formula
    }
    
    func statementFilter() -> String {
        let lookupCell = cell(statementDropdownRow, rowFixed: true, statementDropdownColumn, columnFixed: true)
        let statementColumnRef = findColumn(writer.data.columns, .statement)
        let statementColumn = cell(writer: writer.data, nil, statementColumnRef, columnFixed: true) + ":" + cell(nil, statementColumnRef, columnFixed: true)
        let formula = "((\(lookupCell)=\"\(allStatements)\")+(\(statementColumn)=\(lookupCell)))"
        return formula
    }
}

// MARK: - Data

class DataWriter : WriterBase {
    override var name: String { "Allocations" }
    
    var headerRow = 0
    var dataStartRow = 1
    var dataRow = 1
    
    var expenseCodeColumn: Int!
    var netAmountColumn: Int!
    
    var columns: [Column] = []
    var maxExpenseCount: Int = 0
    
    init(writer: Writer) {
        super.init(writer: writer)
        self.workbook = workbook
    }
    
    func write(statements: [Statement]) {
        
        // Setup sheet
        freezePanes(worksheet: worksheet, row: dataRow, column: 0)
        setSelection(worksheet: worksheet, row: dataStartRow, column: 0)
        hideGridLines(worksheet: worksheet)
        
        // Setup columns
        columns = [Column(id: .bankAccount, title: "Bank Account", dataTable: .bankAccount, dataColumn: "desc", width: 20),
                   Column(id: .statement, title: "Statement", dataTable: .statement, dataColumn: "desc", width: 25),
                   Column(id: .statementDate, title: "Statement Date", cellType: .date, dataTable: .statement, dataColumn: "statementDate", width: 10),
                   Column(id: .sequence, title: "Sequence", cellType: .integer, dataTable: .line, dataColumn: "sequence", width: 8),
                   Column(id: .transDate, title: "Trans Date", cellType: .date, dataTable: .line, dataColumn: "date", width: 10),
                   Column(id: .transType, title: "Trans Type", dataTable: .transType, dataColumn: "code"),
                   Column(id: .transPayee, title: "Trans Payee", dataTable: .line, dataColumn: "payee", width: 15),
                   Column(id: .transNotes, title: "Trans Notes", dataTable: .line, dataColumn: "notes", width: 15),
                   Column(id: .text, title: "Text", dataTable: .line, dataColumn: "text", width: 80),
                   Column(id: .transDrCr, title: "Trans Debit / Credit", dataTable: .line, dataColumn: "drCr", width: 7),
                   Column(id: .transAmount, title: "Trans Amount", cellType: .float, dataTable: .line, dataColumn: "amount", width: 10),
                   Column(id: .transNetAmount, title: "Net Trans Amount", cellType: .floatFormula, rowCalculation: netAmount, width: 10),
                   Column(id: .expenseCode, title: "Expense Code", dataTable: .expenseCode, dataColumn: "code", width: 10),
                   Column(id: .expenseDescription, title: "Expense Description", dataTable: .expenseCode, dataColumn: "desc", width: 20),
                   Column(id: .expenseNumber, title: "Expense Number", cellType: .integer, dataTable: .expenseCode, dataColumn: "export", width: 10),
                   Column(id: .allocDrCr, title: "Alloc Debit / Credit", dataTable: .allocation, dataColumn: "drCr", width: 10),
                   Column(id: .allocAmount, title: "Alloc Amount", cellType: .float, dataTable: .allocation, dataColumn: "amount", width: 10),
                   Column(id: .allocNetAmount, title: "Net Alloc Amount", cellType: .floatFormula, rowCalculation: netAmount, width: 10, total: true),
                   Column(id: .attachment, title: "Attachment", cellType: .url, dataTable: .line, dataColumn: "attachmentUrl", width: 14)]
        
        // Writer column headings
        for (index, column) in columns.enumerated() {
            write(worksheet: worksheet, row: headerRow, column: index, string: column.title, format: writer.titleFormat(column))
            if let width = column.width {
                setColumn(worksheet: worksheet, column: index, width: width)
            }
        }
        
        // Scan lines
        var expenseCounts: [UUID:Int] = [:]
        for statement in statements {
            for line in statement.lines {
                var allocations: [LineAllocation?] = line.allocations
                let allocationTotal: Float = allocations.reduce(0) {($0 + $1!.signedAmount)}
                let lineTotal: Float = line.signedAmount
                if lineTotal != allocationTotal {
                    // Add an unallocated amount
                    allocations.append(LineAllocation(statementLine: line, expenseCode: writer.unallocatedExpenseCode, drCr: line.drCr, amount: (lineTotal - allocationTotal) * line.drCr.mult))
                }
                for allocation in allocations {
                    for (index, column) in columns.enumerated() {
                        if let value = getString(column: column, statement: statement, line: line, allocation: allocation) {
                            write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: index, content: value, showText: (column.cellType == .url ? "View attachment" : nil), format: column.format)
                        } else if let calculation = column.rowCalculation {
                            write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: index, content: calculation(dataRow, index), format: column.format)
                        }
                    }
                    expenseCounts[(allocation?.expenseCode?.id ?? nullUUID), default: 0] += 1
                    dataRow += 1
                }
            }
        }
        maxExpenseCount = Array(expenseCounts.values).max() ?? 0
        
        // Underline description row (thick)
        setConditionalFormat(worksheet: worksheet, fromRow: headerRow, fromColumn: 0, toRow: headerRow, toColumn: columns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatThickUnderline!)

        
        // Put a line between statement lines
        let ids: [ColumnId] = [.bankAccount, .statement, .sequence]
        var formula = "OR("
        for (index, id) in ids.enumerated() {
            if index != 0 {
                formula += ","
            }
            formula += "\(formatCell(id, 0))<>\(formatCell(id,1))"
        }
        formula += ")"
        setConditionalFormat(worksheet: worksheet, fromRow: dataStartRow, fromColumn: 0, toRow: dataRow - 1, toColumn: columns.count + 20, formula: formula, stopIfTrue: false, format: formatUnderline!)

        // Protect the sheet bar cells formatted with unlock
        protect(worksheet: worksheet)
    }
    
    func formatCell(_ id: ColumnId, _ offset: Int) -> String {
        return cell(dataStartRow + offset, findColumn(columns, id), columnFixed: true)
    }
    
    func netAmount(row: Int, column: Int) -> String {
        let id = columns[column].id
        let drCrColumn = findColumn(columns, id == .allocNetAmount ? .allocDrCr : .transDrCr)
        let amountColumn = findColumn(columns, id == .allocNetAmount ? .allocAmount : .transAmount)
        return "=IF(UPPER(\(cell(row, drCrColumn, columnFixed: true))=\"CREDIT\"),1,-1)*\(cell(row, amountColumn, columnFixed: true))"
    }
}

// MARK: - Statement list

class StatementListWriter : WriterBase {
    override var name: String { "Statements" }
    
    var statementStartRow = 0
    var statementRow = 0
    var statementColumn = 0
           
    init(writer: Writer) {
        super.init(writer: writer)
        self.workbook = workbook
    }
    
    func write(statements: [Statement]) {
        statementRow = 0
        write(worksheet: worksheet, row: statementRow, column: statementColumn, string: "All statements")
        statementRow += 1
        for statement in statements {
            write(worksheet: worksheet, row: statementRow, column: statementColumn, string: statement.desc)
            statementRow += 1
        }
        
        workbook_define_name(writer.workbook, "StatementDropdownList", "=\(cell(writer: self, statementStartRow, rowFixed: true, statementColumn, columnFixed: true)):\(cell(writer: self, statementRow - 1, rowFixed: true, statementColumn, columnFixed: true))")
        workbook_define_name(writer.workbook, "Statements", "=\(cell(writer: self, statementStartRow + 1, rowFixed: true, statementColumn, columnFixed: true)):\(cell(writer: self, statementRow - 1, rowFixed: true, statementColumn, columnFixed: true))")
        
        // Protect the sheet bar cells formatted with unlock
        protect(worksheet: worksheet)
    }
}

class StatementDetailWriter : WriterBase {
    override var name: String { statementName }
    
    var statement: Statement
    var statementName = "Statement"
    var bankSequence: Int = 0
    
    var descriptionRow = 0
    var headerRow = 1
    var totalRow = 2
    var dataStartRow = 3
    var dataRow = 3
    
    var descriptionColumn = 0
    
    var expenseCodeColumn: Int!
    var netAmountColumn: Int!
    
    var columns: [Column] = []
        
    init(writer: Writer, statement: Statement, bankSequence: Int) {
        self.statement = statement
        self.bankSequence = bankSequence
        super.init(writer: writer)
        self.workbook = workbook
    }
    
    func write() {
        // Setup sheet
        freezePanes(worksheet: worksheet, row: dataRow, column: 0)
        setSelection(worksheet: worksheet, row: dataRow, column: 0)
        setColor(worksheet: worksheet, color: ((bankSequence % 2 == 0 ? .paleBlue: .paleGrey)))
        
        let description = "\(statement.bankAccount!.desc)  -  \(statement.desc)  -  \(statement.statementDate.toString(format: "dd MMMM yyyy"))"
        write(worksheet: worksheet, row: descriptionRow, column: descriptionColumn, string: description, format: formatBigString)
        
        // Setup columns
        columns = [Column(id: .transDate, title: "Date", cellType: .date, dataTable: .line, dataColumn: "date", width: 10),
                   Column(id: .transType, title: "Type", dataTable: .transType, dataColumn: "code"),
                   Column(id: .transPayee, title: "Payee", dataTable: .line, dataColumn: "payee", width: 15),
                   Column(id: .transNotes, title: "Notes", dataTable: .line, dataColumn: "notes", width: 15),
                   Column(id: .text, title: "Text", dataTable: .line, dataColumn: "text", width: 80),
                   Column(id: .transDrAmount, title: "Debit", cellType: .float, dataCalculation: debitCreditAmount, width: 10, total: true),
                   Column(id: .transCrAmount, title: "Credit", cellType: .float, dataCalculation: debitCreditAmount, width: 7, total: true),
                   Column(id: .transNetAmount, title: "Net", cellType: .float, dataCalculation: netAmount, width: 10, total: true),
                   Column(id: .transBalance, title: "Balance", cellType: .float, dataTable: .line, dataColumn: "balance", width: 10),
                   Column(id: .attachment, title: "Attachment", cellType: .url, dataTable: .line, dataColumn: "attachmentUrl", width: 14)]
        
        // Writer column headings
        for (index, column) in columns.enumerated() {
            write(worksheet: worksheet, row: headerRow, column: index, string: column.title, format: writer.titleFormat(column))
            if let width = column.width {
                setColumn(worksheet: worksheet, column: index, width: width)
            }
        }
        
        // Write body lines
        for line in statement.lines {
            for (index, column) in columns.enumerated() {
                if let value = getString(column: column, statement: statement, line: line) {
                    write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: index, content: value, showText: (column.cellType == .url ? "View attachment" : nil), format: column.format)
                } else if let calculation = column.dataCalculation {
                    write(cellType: column.cellType, worksheet: worksheet, row: dataRow, column: index, content: calculation(dataRow, index, line), format: column.format)
                }
            }
            dataRow += 1
        }
        
        // Total row
        for (index, column) in columns.enumerated() {
            if  column.id == .transDate {
                write(worksheet: worksheet, row: totalRow, column: index, string: "Total", format: formatBold)
            } else if column.total {
                let formula = "=SUM(\(cell(dataStartRow, rowFixed: true, index, columnFixed: true)):\(cell(cell(max(dataStartRow, dataRow - 1), rowFixed: true, index, columnFixed: true))))"
                write(worksheet: worksheet, row: totalRow, column: index, floatFormula: formula, format: formatZeroFloatBold)
            }
        }
        
        // Underline description row (thick)
        setConditionalFormat(worksheet: worksheet, fromRow: descriptionRow, fromColumn: 0, toRow: descriptionRow, toColumn: columns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatThickUnderline!)

        // Underline header row (thin)
        setConditionalFormat(worksheet: worksheet, fromRow: headerRow, fromColumn: 0, toRow: headerRow, toColumn: columns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatUnderline!)

        // Underline total row (thick)
        setConditionalFormat(worksheet: worksheet, fromRow: totalRow, fromColumn: 0, toRow: totalRow, toColumn: columns.count - 1, formula: "TRUE", stopIfTrue: true, format: formatThickUnderline!)
        
        // Protect the sheet bar cells formatted with unlock
        protect(worksheet: worksheet)
    }
    
    func set(name: String) {
        statementName = name
    }
    
    func debitCreditAmount(row: Int, column: Int, viewModel: ViewModel) -> String {
        if let statementLine = viewModel as? StatementLine {
            if columns[column].id == .transDrAmount && statementLine.drCr == .debit {
                return statementLine.amount.toString(places: 2, exact: true)
            } else if columns[column].id == .transCrAmount && statementLine.drCr == .credit {
                return statementLine.amount.toString(places: 2, exact: true)
            } else {
                return ""
            }
        } else {
                return ""
        }
    }
    
    func netAmount(row: Int, column: Int, viewModel: ViewModel) -> String {
        if let statementLine = viewModel as? StatementLine {
            return statementLine.signedAmount.toString(places: 2, exact: true)
        } else {
            return ""
        }
    }
}
// MARK: - Writer base class

class WriterBase {
    
    let fnPrefix = "_xlfn."
    let dynamicFnPrefix = "_xlfn._xlws."
    let paramPrefix = "_xlpm."
    
    var vstack: String { "\(fnPrefix)VSTACK" }
    var hstack: String { "\(fnPrefix)HSTACK" }
    var arrayRef: String { "\(fnPrefix)ANCHORARRAY" }
    var filter: String { "\(dynamicFnPrefix)FILTER" }
    var sortBy: String { "\(dynamicFnPrefix)SORTBY" }
    var unique: String { "\(dynamicFnPrefix)UNIQUE" }
    var byRow: String { "\(fnPrefix)BYROW" }
    var lambda: String { "\(fnPrefix)LAMBDA"}
    var lambdaParam: String { "\(paramPrefix)x"}
    
    var writer: Writer! = nil
    var workbook: UnsafeMutablePointer<lxw_workbook>?
    var worksheet: UnsafeMutablePointer<lxw_worksheet>?
    var formatString: UnsafeMutablePointer<lxw_format>?
    var formatBigString: UnsafeMutablePointer<lxw_format>?
    var formatCenteredString: UnsafeMutablePointer<lxw_format>?
    var formatZeroBlank: UnsafeMutablePointer<lxw_format>?
    var formatInt: UnsafeMutablePointer<lxw_format>?
    var formatFloat: UnsafeMutablePointer<lxw_format>?
    var formatFloatUnderline: UnsafeMutablePointer<lxw_format>?
    var formatZeroInt: UnsafeMutablePointer<lxw_format>?
    var formatZeroFloat: UnsafeMutablePointer<lxw_format>?
    var formatZeroFloatBold: UnsafeMutablePointer<lxw_format>?
    var formatFloatBold: UnsafeMutablePointer<lxw_format>?
    var formatBold: UnsafeMutablePointer<lxw_format>?
    var formatBoldNoWrap: UnsafeMutablePointer<lxw_format>?
    var formatTopBold: UnsafeMutablePointer<lxw_format>?
    var formatRightBold: UnsafeMutablePointer<lxw_format>?
    var formatCenteredBold: UnsafeMutablePointer<lxw_format>?
    var formatCenteredBoldUnlocked: UnsafeMutablePointer<lxw_format>?
    var formatBoldUnderline: UnsafeMutablePointer<lxw_format>?
    var formatWrapText: UnsafeMutablePointer<lxw_format>?
    var formatRightBoldUnderline: UnsafeMutablePointer<lxw_format>?
    var formatFloatBoldUnderline: UnsafeMutablePointer<lxw_format>?
    var formatPercent: UnsafeMutablePointer<lxw_format>?
    var formatDate: UnsafeMutablePointer<lxw_format>?
    var formatRed: UnsafeMutablePointer<lxw_format>?
    var formatRedHatched: UnsafeMutablePointer<lxw_format>?
    var formatYellow: UnsafeMutablePointer<lxw_format>?
    var formatGrey: UnsafeMutablePointer<lxw_format>?
    var formatFaint: UnsafeMutablePointer<lxw_format>?
    var formatNotActive: UnsafeMutablePointer<lxw_format>?
    var formatNoHomeClub: UnsafeMutablePointer<lxw_format>?
    var formatNotPaid: UnsafeMutablePointer<lxw_format>?
    var formatBorderedBannerString: UnsafeMutablePointer<lxw_format>?
    var formatBorderedBannerRightString: UnsafeMutablePointer<lxw_format>?
    var formatBorderedString: UnsafeMutablePointer<lxw_format>?
    var formatBorderedInt: UnsafeMutablePointer<lxw_format>?
    var formatBorderedFloat: UnsafeMutablePointer<lxw_format>?
    var formatBorderedPercent: UnsafeMutablePointer<lxw_format>?
    var formatBannerIndentedString: UnsafeMutablePointer<lxw_format>?
    var formatBannerCenteredString: UnsafeMutablePointer<lxw_format>?
    var formatBannerFloat: UnsafeMutablePointer<lxw_format>?
    var formatBannerNumeric: UnsafeMutablePointer<lxw_format>?
    var formatBodyString: UnsafeMutablePointer<lxw_format>?
    var formatBodyCenteredString: UnsafeMutablePointer<lxw_format>?
    var formatBodyCenteredInt: UnsafeMutablePointer<lxw_format>?
    var formatBodyFloat: UnsafeMutablePointer<lxw_format>?
    var formatBodyNumeric: UnsafeMutablePointer<lxw_format>?
    var formatUnderline: UnsafeMutablePointer<lxw_format>?
    var formatThickUnderline: UnsafeMutablePointer<lxw_format>?
    var formatLeftline: UnsafeMutablePointer<lxw_format>?
    var formatAllThickLines: UnsafeMutablePointer<lxw_format>?
    var formatHyperlink: UnsafeMutablePointer<lxw_format>?
    
    var name: String { fatalError() }
    
    init(writer: Writer? = nil) {
        if let writer = writer {
            self.writer = writer
        }
    }
    
    func prepare(workbook: UnsafeMutablePointer<lxw_workbook>?) {
        self.workbook = workbook
        var fullName = ""
        fullName += name
        worksheet = workbook_add_worksheet(workbook, fullName)
        worksheet_set_zoom(worksheet, UInt16(Settings.current.defaultWorksheetZoom))
        if let writer = writer {
            // Copy from writer
            self.formatString = writer.formatString
            self.formatBigString = writer.formatBigString
            self.formatCenteredString = writer.formatCenteredString
            self.formatZeroBlank = writer.formatZeroBlank
            self.formatInt = writer.formatInt
            self.formatFloat = writer.formatFloat
            self.formatFloatUnderline = writer.formatFloatUnderline
            self.formatZeroInt = writer.formatZeroInt
            self.formatZeroFloat = writer.formatZeroFloat
            self.formatZeroFloatBold = writer.formatZeroFloatBold
            self.formatFloatBold = writer.formatFloatBold
            self.formatBold = writer.formatBold
            self.formatBoldNoWrap = writer.formatBoldNoWrap
            self.formatTopBold = writer.formatTopBold
            self.formatCenteredBold = writer.formatCenteredBold
            self.formatCenteredBoldUnlocked = writer.formatCenteredBoldUnlocked
            self.formatRightBold = writer.formatRightBold
            self.formatBoldUnderline = writer.formatBoldUnderline
            self.formatRightBoldUnderline = writer.formatRightBoldUnderline
            self.formatFloatBoldUnderline = writer.formatFloatBoldUnderline
            self.formatWrapText = writer.formatWrapText
            self.formatPercent = writer.formatPercent
            self.formatDate = writer.formatDate
            self.formatRed = writer.formatRed
            self.formatRedHatched = writer.formatRedHatched
            self.formatYellow = writer.formatYellow
            self.formatGrey = writer.formatGrey
            self.formatFaint = writer.formatFaint
            self.formatNotActive = writer.formatNotActive
            self.formatNoHomeClub = writer.formatNoHomeClub
            self.formatNotPaid = writer.formatNotPaid
            self.formatBorderedBannerString = writer.formatBorderedBannerString
            self.formatBorderedBannerRightString = writer.formatBorderedBannerRightString
            self.formatBorderedString = writer.formatBorderedString
            self.formatBorderedInt = writer.formatBorderedInt
            self.formatBorderedFloat = writer.formatBorderedFloat
            self.formatBorderedPercent = writer.formatBorderedPercent
            self.formatBannerIndentedString = writer.formatBannerIndentedString
            self.formatBannerCenteredString = writer.formatBannerCenteredString
            self.formatBannerFloat = writer.formatBannerFloat
            self.formatBannerNumeric = writer.formatBannerNumeric
            self.formatBodyString = writer.formatBodyString
            self.formatBodyCenteredString = writer.formatBodyCenteredString
            self.formatBodyCenteredInt = writer.formatBodyCenteredInt
            self.formatBodyFloat = writer.formatBodyFloat
            self.formatBodyNumeric = writer.formatBodyNumeric
            self.formatUnderline = writer.formatUnderline
            self.formatThickUnderline = writer.formatThickUnderline
            self.formatLeftline = writer.formatLeftline
            self.formatAllThickLines = writer.formatAllThickLines
            self.formatHyperlink = writer.formatHyperlink
        }
    }
    
    // MARK: - Utility routines
    
    func findColumn(_ columns: [Column], _ id: ColumnId) -> Int {
        columns.firstIndex(where: {$0.id == id})!
    }
    
    func getString(column: Column, statement: Statement? = nil, line: StatementLine? = nil, allocation: LineAllocation? = nil, expenseCode: ExpenseCode? = nil) -> String? {
        var value: String?
        if let dataTable = column.dataTable, let dataColumn = column.dataColumn {
            value = switch dataTable {
            case .bankAccount:
                statement?.bankAccount?.stringValue(for: dataColumn)
            case.statement:
                statement?.stringValue(for: dataColumn)
            case .line:
                line?.stringValue(for: dataColumn)
            case .allocation:
                allocation?.stringValue(for: dataColumn)
            case .expenseCode:
                (allocation?.expenseCode ?? expenseCode)?.stringValue(for: dataColumn)
            case .expenseSection:
                (allocation?.expenseCode ?? expenseCode)?.expenseSection?.stringValue(for: dataColumn)
            case .transType:
                line?.transType?.stringValue(for: dataColumn)
            }
        }
        return value
    }
    
    fileprivate func createMacroButton(worksheet: UnsafeMutablePointer<lxw_worksheet>?, title: String, macro: String, row: Int, column: Int, height: Int = 30, width: Int = 60, xScale: Double = 1.5, yScale: Double = 1.5, xOffset: Int = 2, yOffset: Int = 2) {
        // Add macro buttons
        var options = lxw_button_options()
        // options.macro = UnsafeMutablePointer<Int8>(mutating: (macro as NSString).utf8String)
        macro.withCString { macro in
            options.macro = macro
            // options.caption = UnsafeMutablePointer<Int8>(mutating: (title as NSString).utf8String)
            title.withCString { title in
                options.caption = title
                options.height = UInt16(height)
                options.width = UInt16(width)
                options.x_scale = xScale
                options.y_scale = yScale
                options.x_offset = Int32(xOffset)
                options.y_offset = Int32(yOffset)
                worksheet_insert_button(worksheet, lxw_row_t(row + 1), lxw_col_t(column + 1), &options)
            }
        }
    }
    
    fileprivate func formatFrom(cellType: CellType? = nil) -> UnsafeMutablePointer<lxw_format>? {
        var format = formatInt
        if let cellType = cellType {
            switch cellType {
            case .date:
                format = formatDate
            case .float, .floatFormula:
                format = formatFloat
            case .string, .stringFormula:
                format = formatZeroBlank
            case .url:
                format = formatHyperlink
            default:
                break
            }
        }
        return format
    }
    
    fileprivate func nameColumn(name: String, element: Int) -> String {
        if name == "" {
            return ""
        } else {
            let names = name.components(separatedBy: " ")
            if element == 0 {
                var otherNames = names
                otherNames.removeLast()
                return otherNames.joined(separator: " ")
            } else {
                return names.last!
            }
        }
    }
    
    func cell(writer: WriterBase? = nil, _ row: Int?, rowFixed: Bool = false, _ column: Int, columnFixed: Bool = false) -> String {
        let rowRef = (row == nil ? "" : rowRef(row!, fixed: rowFixed))
        let columnRef = columnRef(column, fixed: columnFixed)
        return cell(writer: writer, "\(columnRef)\(rowRef)")
    }
    
    func cell(writer: WriterBase? = nil, _ cellRef: String) -> String {
        var roundRef = ""
        if let writer = writer {
            roundRef = "'\(writer.name)'!"
        }
        return "\(roundRef)\(cellRef)"
    }
    
    func rowRef(_ row: Int, fixed: Bool = false) -> String {
        let rowRef = (fixed ? "$" : "") + "\(row + 1)"
        return rowRef
    }
    
    func columnRef(_ column: Int, fixed: Bool = false) -> String {
        var columnRef = ""
        var remaining = column
        while remaining >= 0 {
            let letter = remaining % 26
            columnRef = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".mid(letter,1) + columnRef
            remaining = ((remaining - letter) / 26) - 1
        }
        return (fixed ? "$" : "") + columnRef
    }
    
    func columnNumber(_ ref: String) -> Int {
        var result = 0
        for index in 0..<ref.count {
            let letter = ref.mid(index,1)
            result = (result * 26) + ("ABCDEFGHIJKLMNOPQRSTUVWXYZ".position(letter) ?? 0)
        }
        return result
    }
    
    // MARK: - Helper routines
    
    func write(cellType: CellType, worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, content: String, showText: String? = nil, dynamic: Bool = false, format: UnsafeMutablePointer<lxw_format>? = nil) {
        switch cellType {
        case .string:
            write(worksheet: worksheet, row: row, column: column, string: content, format: format)
        case .url:
            write(worksheet: worksheet, row: row, column: column, url: content, showText: showText, format: format)
        case .integer:
            let formatter = NumberFormatter()
            formatter.numberStyle = .none
            if let number = formatter.number(from: content) {
                let integer = Int(truncating: number)
                write(worksheet: worksheet, row: row, column: column, integer: integer, format: format ?? formatInt)
            } else {
                write(worksheet: worksheet, row: row, column: column, string: content, format: format ?? formatInt)
            }
        case .date:
            if let date = Utility.dateFromString(content) {
                write(worksheet: worksheet, row: row, column: column, date: date, format: format)
            } else {
                write(worksheet: worksheet, row: row, column: column, string: content, format: format ?? formatDate)
            }
        case .float:
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            if let number = formatter.number(from: content) {
                let float = Float(truncating: number)
                write(worksheet: worksheet, row: row, column: column, float: float, format: format ?? formatFloat)
            } else {
                write(worksheet: worksheet, row: row, column: column, string: content, format: format ?? formatFloat)
            }
        case .stringFormula:
            if dynamic {
                write(worksheet: worksheet, row: row, column: column, dynamicFormula: content, format: format)
            } else {
                write(worksheet: worksheet, row: row, column: column, formula: content, format: format)
            }
        case .integerFormula:
        if dynamic {
            write(worksheet: worksheet, row: row, column: column, dynamicIntegerFormula: content, format: format ?? formatInt)
        } else {
            write(worksheet: worksheet, row: row, column: column, integerFormula: content, format: format ?? formatInt)
        }
        case .floatFormula:
            if dynamic {
                write(worksheet: worksheet, row: row, column: column, dynamicFloatFormula: content, format: format ?? formatFloat)
            } else {
                write(worksheet: worksheet, row: row, column: column, floatFormula: content, format: format ?? formatFloat)
            }
        case .dateFormula:
            if dynamic {
                write(worksheet: worksheet, row: row, column: column, dynamicDateFormula: content, format: format ?? formatDate)
            } else {
                write(worksheet: worksheet, row: row, column: column, dateFormula: content, format: format ?? formatDate)
            }
        default:
            break
        }
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, string: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        worksheet_write_string(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), string, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, url: String, showText: String? = nil, format: UnsafeMutablePointer<lxw_format>? = nil) {
        // Need to change url to relative to output file
        if let outputFileUrl = URL(string: "file://\(writer.filename!)"), let absoluteUrl = URL(string: url) {
            var relativeUrl = absoluteUrl.relativePath(fromDirectoryOf: outputFileUrl)
            relativeUrl = relativeUrl?.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? relativeUrl
            worksheet_write_url_opt(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), relativeUrl, format, showText, nil)
        }
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, integer: Int, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatInt
        worksheet_write_number(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), Double(integer), format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, float: Float, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatFloat
        worksheet_write_number(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), Double(float), format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, formula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        worksheet_write_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), formula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, date: Date, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatDate
        worksheet_write_unixtime(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), Int64(date.timeIntervalSince1970), format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, dateFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatDate
        worksheet_write_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), dateFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, dynamicDateFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatDate
        worksheet_write_dynamic_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), dynamicDateFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, integerFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatInt
        worksheet_write_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), integerFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, floatFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatFloat
        worksheet_write_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), floatFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, dynamicFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        worksheet_write_dynamic_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), dynamicFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, dynamicIntegerFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatInt
        worksheet_write_dynamic_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), dynamicIntegerFormula, format)
    }
    
    func write(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, dynamicFloatFormula: String, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let format = format ?? formatFloat
        worksheet_write_dynamic_formula(worksheet, lxw_row_t(Int32(row)), lxw_col_t(Int32(column)), dynamicFloatFormula, format)
    }
    
    fileprivate func writeDynamicReference(rowNumber: Int, columnNumber: Int, content: ()->String, cellType: CellType? = nil, format: UnsafeMutablePointer<lxw_format>? = nil) {
        
        let row = lxw_row_t(Int32(rowNumber))
        let column = lxw_col_t(Int32(columnNumber))
        let maxRow = lxw_row_t(Int32(Settings.current.largestPlayerCount + rowNumber - 1))
        let format = format ?? formatFrom(cellType: cellType)
        worksheet_write_dynamic_array_formula(worksheet, row, column, maxRow, column, content(), format)
    }
    
    func setConditionalFormat(worksheet: UnsafeMutablePointer<lxw_worksheet>?, fromRow: Int, fromColumn: Int, toRow: Int, toColumn: Int, formula: String, checkDuplicates: Bool = false, stopIfTrue: Bool = true, format: UnsafeMutablePointer<lxw_format>, duplicateFormat: UnsafeMutablePointer<lxw_format>? = nil) {
        let formula = formula
        var conditionalFormat = lxw_conditional_format()
        conditionalFormat.type = UInt8(LXW_CONDITIONAL_TYPE_FORMULA.rawValue)
        // conditionalFormat.value_string = UnsafeMutablePointer<CChar>(mutating: NSString(string: formula).utf8String)
        formula.withCString { formula in
            conditionalFormat.value_string = formula
            conditionalFormat.stop_if_true = stopIfTrue ? 1 : 0
            conditionalFormat.format = format
            
            worksheet_conditional_format_range(worksheet, lxw_row_t(Int32(fromRow)), lxw_col_t(Int32(fromColumn)), lxw_row_t(Int32(toRow)), lxw_col_t(Int32(toColumn)), &conditionalFormat)
        }
        
        if checkDuplicates {
            var dupFormat = lxw_conditional_format()
            dupFormat.type = UInt8(LXW_CONDITIONAL_TYPE_DUPLICATE.rawValue)
            dupFormat.format = duplicateFormat ?? format
            
            worksheet_conditional_format_range(worksheet, lxw_row_t(Int32(fromRow)), lxw_col_t(Int32(fromColumn)), lxw_row_t(Int32(toRow)), lxw_col_t(Int32(toColumn)), &dupFormat)
        }
    }
    
    func setSelection(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int) {
        let row = lxw_row_t(Int32(row))
        let column = lxw_col_t(Int32(column))
        worksheet_set_selection(worksheet, row, column, row, column)
    }
    
    func setDataValidation(row: Int, column: Int, formula: String, warning: Bool = false) {
        let row = lxw_row_t(Int32(row))
        let column = lxw_col_t(Int32(column))
        var validation = lxw_data_validation()
        validation.validate = UInt8(LXW_VALIDATION_TYPE_LIST_FORMULA.rawValue)
        validation.criteria = UInt8(LXW_VALIDATION_CRITERIA_EQUAL_TO.rawValue)
        if warning {
            validation.error_type = UInt8(LXW_VALIDATION_ERROR_TYPE_WARNING.rawValue)
        }
        // validation.value_formula = UnsafeMutablePointer<CChar>(mutating: NSString(string: formula).utf8String)
        formula.withCString { formula in
            validation.value_formula = formula
            worksheet_data_validation_cell(worksheet, row, column, &validation)
        }
    }
    
    func setColumn(worksheet: UnsafeMutablePointer<lxw_worksheet>?, column: Int, toColumn: Int? = nil, width: Float? = nil, hidden: Bool = false, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let toColumn = lxw_col_t(Int32(toColumn ?? column))
        let column = lxw_col_t(Int32(column))
        let width = (width == nil ? LXW_DEF_COL_WIDTH : Double(width!))
        if hidden {
            var options = lxw_row_col_options()
            options.hidden = 1
            worksheet_set_column_opt(worksheet, column, toColumn, width, format, &options)
        } else {
            worksheet_set_column_opt(worksheet, column, toColumn, width, format, nil)
        }
    }
    
    func setRow(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, group: Bool = false, hidden: Bool = false, collapsed: Bool = false, format: UnsafeMutablePointer<lxw_format>? = nil, height: Float? = nil) {
        let row = lxw_row_t(Int32(row))
        let height = (height == nil ? LXW_DEF_ROW_HEIGHT : Double(height!))
        if group {
            var options = lxw_row_col_options()
            options.level = 1
            options.hidden = hidden ? 1 : 0
            options.collapsed = collapsed ? 1 : 0
            worksheet_set_row_opt(worksheet, row, height, format, &options)
        } else {
            worksheet_set_row_opt(worksheet, row, height, format, nil)
        }
    }
    
    func mergeCells(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int, toRow: Int? = nil, toColumn: Int? = nil, format: UnsafeMutablePointer<lxw_format>? = nil) {
        let toRow = lxw_row_t(Int32(toRow ?? row))
        let toColumn = lxw_col_t(Int32(toColumn ?? column))
        let row = lxw_row_t(Int32(row))
        let column = lxw_col_t(Int32(column))
        worksheet_merge_range(worksheet, row, column, toRow, toColumn, "", format)
    }
    
    func freezePanes(worksheet: UnsafeMutablePointer<lxw_worksheet>?, row: Int, column: Int) {
        let row = lxw_row_t(Int32(row))
        let column = lxw_col_t(Int32(column))
        worksheet_freeze_panes(worksheet, row, column)
    }
    
    func protect(worksheet: UnsafeMutablePointer<lxw_worksheet>?) {
        //worksheet_protect(worksheet, nil, nil)
    }
    
    func hideGridLines(worksheet: UnsafeMutablePointer<lxw_worksheet>?, display: Bool = true, print: Bool = true) {
        var setting: lxw_gridlines
        if display {
            if print {
                setting = LXW_HIDE_ALL_GRIDLINES
            } else {
                setting = LXW_SHOW_SCREEN_GRIDLINES
            }
        } else {
            if print {
                setting = LXW_SHOW_PRINT_GRIDLINES
            } else {
                setting = LXW_SHOW_ALL_GRIDLINES
            }
        }
        worksheet_gridlines(worksheet, UInt8(setting.rawValue))
    }
    
    func setColor(worksheet: UnsafeMutablePointer<lxw_worksheet>?, color: FormatColor) {
        worksheet_set_tab_color(worksheet, color.lx_color)
    }
    
    // MARK: - Format helpers
    
    func setupFormats() {
        formatString = format(align: .left)
        formatBigString = format(bold: true, fontSize: 18)
        formatCenteredString = format(align: .center)
        formatZeroBlank = format(align: .left, number: "0;-0;")
        formatInt = format(align: .right, number: "0;-0;")
        formatFloat = format(align: .right, number: "0.00;-0.00;")
        formatFloatUnderline = format(align: .right, number: "0.00;-0.00;", edges: [.bottom], weight: .thin)
        formatZeroInt = format(align: .right, number: "0")
        formatZeroFloat = format(align: .right, number: "0.00")
        formatZeroFloatBold = format(align: .right, bold: true, number: "0.00")
        formatFloatBold = format(align: .right, bold: true, number: "0.00;-0.00;")
        formatDate = format(align: .left, number: "dd/MM/yyyy")
        formatPercent = format(align: .right, number: "0.00%")
        formatBold = format(bold: true, wrap: true)
        formatBoldNoWrap = format(bold: true)
        formatTopBold = format(verticalAlign: .top, bold: true, wrap: true)
        formatCenteredBold = format(align: .center, bold: true, wrap: true)
        formatCenteredBoldUnlocked = format(align: .center, bold: true, wrap: true, unlocked: true)
        formatRightBold = format(align: .right, bold: true, wrap: true, number: "0;-0;")
        formatBoldUnderline = format(bold: true, wrap: true, edges: [.bottom], weight: .thin)
        formatRightBoldUnderline = format(align: .right, bold: true, wrap: true, number: "0;-0;", edges: [.bottom], weight: .thin)
        formatFloatBoldUnderline = format(align: .right, bold: true, wrap: true, number: "0.00;-0.00;", edges: [.bottom], weight: .thin)
        formatWrapText = format(wrap: true)
        
        formatRed = format(backgroundColor: .red, fontColor: .white)
        formatRedHatched = format(backgroundColor: .red, fontColor: .white, pattern: .hatched)
        formatYellow = format(backgroundColor: .yellow)
        formatGrey = format(backgroundColor: .grey)
        formatFaint = format(fontColor: .faint)
        formatNotActive = format(backgroundColor: .notActive, fontColor: .white)
        formatNoHomeClub = format(align: .left, number: "0.00;-0.00;\"No Home Club\"", backgroundColor: .noHomeClub, fontColor: .white)
        formatNotPaid = format(backgroundColor: .notPaid)
        
        formatBorderedBannerString = format(align: .left, verticalAlign: .bottom, bold: true, wrap: true, backgroundColor: .greyBanner, fontColor: .white, pattern: .solid, edges: [.all], weight: .thin)
        formatBorderedBannerRightString = format(align: .right, verticalAlign: .bottom, bold: true, wrap: true, backgroundColor: .greyBanner, fontColor: .white, pattern: .solid, edges: [.all], weight: .thin)
        formatBorderedString = format(align: .left, verticalAlign: .bottom, edges: [.all], weight: .thin)
        formatBorderedInt = format(align: .right, verticalAlign: .bottom, number: "0", edges: [.all], weight: .thin)
        formatBorderedFloat = format(align: .right, verticalAlign: .bottom, number: "0.00", edges: [.all], weight: .thin)
        formatBorderedPercent = format(align: .right, verticalAlign: .bottom, number: "0.00%", edges: [.all], weight: .thin)
        
        formatBannerIndentedString = format(align: .left, verticalAlign: .middle, bold: true, wrap: true, indent: 2, backgroundColor: .banner, fontColor: .white, pattern: .solid)
        formatBannerCenteredString = format(align: .center, verticalAlign: .middle, bold: true, wrap: true, indent: 2, backgroundColor: .banner, fontColor: .white, pattern: .solid)
        formatBannerFloat = formatBannerCenteredString
        formatBannerNumeric = formatBannerCenteredString
        
        formatBodyString = format(align: .left, verticalAlign: .middle, indent: 2)
        formatBodyCenteredString = format(align: .center, verticalAlign: .middle)
        formatBodyCenteredInt = format(align: .center, verticalAlign: .middle, number: "0;-0;")
        formatBodyFloat = format(align: .center, verticalAlign: .middle, number: "0.00;-0.00;")
        formatBodyNumeric = formatBodyCenteredString
        
        formatUnderline = format(edges: [.bottom], weight: .thin)
        formatThickUnderline = format(align: .right, number: "0.00;-0.00;", edges: [.bottom], weight: .thick)
        formatLeftline = format(edges: [.leading], weight: .thin)
        formatAllThickLines = format(edges: [.leading, .trailing, .top, .bottom], weight: .thick)
        
        formatHyperlink = format(fontColor: .hyperlink, underline: true)
    }
    
    func format(align: FormatAlign? = nil,
                verticalAlign: FormatVerticalAlign? = nil,
                bold: Bool = false,
                wrap: Bool = false,
                number: String? = nil,
                indent: Int? = nil,
                backgroundColor: FormatColor? = nil,
                fontColor: FormatColor? = nil,
                pattern: FormatPattern? = nil,
                fontSize: Double? = nil,
                borders: [(edges: [FormatEdge], weight: FormatWeight)]? = nil,
                edges: [FormatEdge] = [],
                weight: FormatWeight? = nil,
                underline: Bool = false,
                unlocked: Bool = false)-> UnsafeMutablePointer<lxw_format>? {
        
        let format = workbook_add_format(workbook)
        if let align = align {
            format_set_align(format, align.lx_align)
        }
        if let verticalAlign = verticalAlign {
            format_set_align(format, verticalAlign.lx_align)
        }
        if bold {
            format_set_bold(format)
        }
        if wrap {
            format_set_text_wrap(format)
        }
        if let number = number {
            format_set_num_format(format, number)
        }
        if let indent = indent {
            format_set_indent(format, UInt8(indent))
        }
        if let pattern = pattern {
            format_set_pattern (format, pattern.lx_pattern)
        }
        if let fontSize = fontSize {
            format_set_font_size(format, fontSize)
        }
        if let backgroundColor = backgroundColor {
            format_set_bg_color(format, backgroundColor.lx_color)
        }
        if let fontColor = fontColor {
            format_set_font_color(format, fontColor.lx_color)
        }
        if underline {
            format_set_underline(format, UInt8(LXW_UNDERLINE_SINGLE.rawValue))
        }
        if unlocked {
            format_set_unlocked(format)
        }
        var borders = borders ?? []
        if let weight = weight, !edges.isEmpty {
            borders.append((edges: edges, weight: weight))
        }
        for border in borders {
            for edge in border.edges {
                edge.setBorder(format: format, weight: border.weight)
            }
        }
        
        return format
    }
    
    enum FormatAlign {
        case left
        case center
        case right
        
        var lx_align: UInt8 {
            switch self {
            case .left:
                UInt8(LXW_ALIGN_LEFT.rawValue)
            case .center:
                UInt8(LXW_ALIGN_CENTER.rawValue)
            case .right:
                UInt8(LXW_ALIGN_RIGHT.rawValue)
            }
        }
    }
    
    enum FormatVerticalAlign {
        case top
        case middle
        case bottom
        
        var lx_align: UInt8 {
            switch self {
            case .top:
                UInt8(LXW_ALIGN_VERTICAL_TOP.rawValue)
            case .middle:
                UInt8(LXW_ALIGN_VERTICAL_CENTER.rawValue)
            case .bottom:
                UInt8(LXW_ALIGN_VERTICAL_BOTTOM.rawValue)
            }
        }
    }
    
    enum FormatEdge : CaseIterable {
        case leading
        case trailing
        case top
        case bottom
        case all
        
        func setBorder(format: UnsafeMutablePointer<lxw_format>?, weight: FormatWeight) {
            switch self {
            case .leading:
                format_set_left(format, weight.lx_weight)
            case .trailing:
                format_set_right(format, weight.lx_weight)
            case .top:
                format_set_top(format, weight.lx_weight)
            case .bottom:
                format_set_bottom(format, weight.lx_weight)
            case .all:
                FormatEdge.realCases.forEach { edge in
                    edge.setBorder(format: format, weight: weight)
                }
            }
        }
        
        static var realCases : [FormatEdge] {
            FormatEdge.allCases.filter({$0 != .all})
        }
        
    }
    
    enum FormatWeight {
        case none
        case thin
        case medium
        case thick
        
        var lx_weight: UInt8 {
            switch self {
            case .none:
                UInt8(LXW_BORDER_NONE.rawValue)
            case .thin:
                UInt8(LXW_BORDER_THIN.rawValue)
            case .medium:
                UInt8(LXW_BORDER_MEDIUM.rawValue)
            case .thick:
                UInt8(LXW_BORDER_THICK.rawValue)
            }
        }
    }
    
    enum FormatPattern {
        case solid
        case hatched
        
        var lx_pattern: UInt8 {
            switch self {
            case .solid:
                UInt8(LXW_PATTERN_SOLID.rawValue)
            case .hatched:
                UInt8(LXW_PATTERN_LIGHT_UP.rawValue)
            }
        }
    }
    
    enum FormatColor {
        case black
        case white
        case red
        case yellow
        case grey
        case faint
        case banner
        case greyBanner
        case gold
        case silver
        case bronze
        case notActive
        case noHomeClub
        case notPaid
        case hyperlink
        case paleBlue
        case paleGrey
        
        var color: Int {
            switch self {
            case .black:
                excelBlack.rgbValue
            case .white:
                excelWhite.rgbValue
            case .red:
                excelRed.rgbValue
            case .yellow:
                excelYellow.rgbValue
            case .grey:
                excelGrey.rgbValue
            case .faint:
                excelFaint.rgbValue
            case .banner:
                excelBanner.rgbValue
            case .greyBanner:
                excelGreyBanner.rgbValue
            case .gold:
                excelGold.rgbValue
            case .silver:
                excelSilver.rgbValue
            case .bronze:
                excelBronze.rgbValue
            case .notActive:
                excelNotActive.rgbValue
            case .noHomeClub:
                excelNoHomeClub.rgbValue
            case .notPaid:
                excelNotPaid.rgbValue
            case .hyperlink:
                excelHyperlink.rgbValue
            case .paleBlue:
                excelPaleBlue.rgbValue
            case .paleGrey:
                excelPaleGrey.rgbValue
            }
        }
        
        var lx_color: lxw_color_t {
            UInt32(self.color)
        }
    }
    
    enum FormatType: CaseIterable {
        case largeCenter
        case center
        case left
        
        var fontSize: Double {
            switch self {
            case .largeCenter: 18
            default: 11
            }
        }
        
        var alignment: FormatAlign {
            switch self {
            case .left: .left
            default: .center
            }
        }
    }
}
