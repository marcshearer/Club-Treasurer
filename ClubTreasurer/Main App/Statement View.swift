//
//  Statement View.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 22/11/2026.
//

import SwiftUI
import UniformTypeIdentifiers

struct StatementView: View {
    @Environment(\.dismiss) var dismiss
    var newStatement: Bool
    @State var statement: Statement
    @Binding var path: NavigationPath

    @Namespace private var autoComplete
    @State var message: String = ""
    @State private var droppedFiles: [(filename: String, contents: String)] = []
    @State private var dropZoneEntered = false
    @State private var isImporting = false
    @State private var bodyContentWidth: CGFloat = 0
    @State private var scrollViewWidth: CGFloat = 0
    @State private var datePickerPresented = false
    @State private var selectedExpenseCode: ExpenseCode? = nil
    @State private var showSearchValues = false
    @State private var splitLine: StatementLineExtension? = nil
    private let uttypes = [UTType.data]
    @State private var status: String = ""
    @State private var data: [StatementLineExtension] = []
    @State private var actionAttachmentLine: StatementLineExtension?
    @FocusState private var focus: FocusField?
    @State private var expenseCodeData: [AutoCompleteData] = []
    @State private var selected: Int? = nil
    @State private var bridge = AutoCompleteBridge()
    @State var code: String = ""
    @State var desc: String = ""
    
    private let id = statementViewId
    
    private var scrollbarWidth: CGFloat {
        max(0, scrollViewWidth - bodyContentWidth)
    }
    
    private var title: Binding<String> {
        Binding {
            statement.desc == "" ? (statement.isNew ? "New Statement" : "Untitled Statement") : statement.desc + " - \(status)"
        } set: { _ in
        }
    }
    
    let columns = [ GridItem(.fixed(80)), GridItem(.fixed(70)), GridItem(.flexible(minimum: 100, maximum: 600), spacing: 8, alignment: .leading), GridItem(.fixed(70)), GridItem(.fixed(70)), GridItem(.fixed(90)), GridItem(.fixed(100)) ]
    
    var body: some View {
        StandardView("Statement", slideInId: id) {
            ZStack {
                VStack(spacing: 0) {
                    let bannerOptions = [BannerOption(image: AnyView(Image(systemName: "rectangle.grid.3x3")), likeBack: true, action: { Write.statements([statement])
                    })]
                    Banner(title: title, backAction: backAction, escapeToDismiss: true, leftTitle: true, optionMode: .buttons, options: bannerOptions)
                    
                    InsetView(title: "Details", color: Palette.alternate) {
                        VStack(alignment: .leading, spacing: 0) {
                            Leading {
                                Input(title: "Description", field: $statement.desc, message: $message, topSpace: 0, width: 400, minWidth: 200, inlineTitle: true, inlineTitleWidth: 120, cornerRadius: 10, focus: $focus, focusValue: FocusField.desc)
                                    .onChange(of: statement.desc, initial: true) { _, newValue in
                                        message = statement.saveMessage
                                        onChange()
                                    }
                                Spacer().frame(width: 20)
                                HStack {
                                    Spacer().frame(width: 10)
                                    VStack(spacing: 0) {
                                        Spacer().frame(height: 14)
                                        Button {
                                            datePickerPresented.toggle()
                                        } label: {
                                            Display(title: "Statement Date", field: statement.statementDate.toString(format: "d MMMM yyyy"), width: 150, cornerRadius: 10, inlineTitle: true, inlineTitleWidth: 120)
                                                .popover(isPresented: $datePickerPresented, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                                                    DatePicker("", selection: $statement.statementDate, in: ...Date(), displayedComponents: .date)
                                                        .focusEffectDisabled()
                                                        .datePickerStyle(.graphical)
                                                        .padding()
                                                        .font(inputFont)
                                                        .onChange(of: statement.statementDate) { _, newValue in
                                                            statement.statementDate = Date.startOfDay(from: newValue)!
                                                            datePickerPresented = false
                                                        }
                                                        .controlSize(.large)
                                                }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .focusable(false)
                            }
                            Spacer().frame(height: 14) // To match the message
                        }
                    }
                    
                    if !data.isEmpty {
                        InsetView(title: "Coding", color: Palette.tile) {
                            VStack(alignment: .leading, spacing: 0) {
                                Spacer().frame(height: 14) // To match the message
                                Leading {
                                    ExpenseCodeView(expenseCode: $selectedExpenseCode, expenseCodeData: $expenseCodeData, selected: $selected, autoComplete: autoComplete, bridge: bridge, width: 350, inlineTitleWidth: 120, codeWidth: 110, focus: $focus, blockForwardFocus: true)
                                    Spacer().frame(width: 30)
                                    LeadingText("Choose code and apply to lines")
                                        .lineLimit(2)
                                        .frame(width: 220)
                                        .font(inputFont)
                                }
                                Spacer().frame(height: 14) // To match the message
                            }
                        }
                        .disabled(message != "")
                        
                        InsetView(title: "Statement Lines", color: Palette.alternate) {
                            VStack(spacing: 0) {
                                LazyVGrid(columns: columns, spacing: 0) {
                                    Text("Date")
                                        .frame(maxWidth: .infinity, alignment: .center)
                                    Text("Type")
                                        .frame(maxWidth: .infinity, alignment: .center)
                                    Text("Description")
                                        .lineLimit(1)
                                        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                                    Text("Debit")
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("Credit")
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("Allocated")
                                        .frame(maxWidth: .infinity, alignment: .center)
                                    Text("Actions")
                                        .frame(maxWidth: .infinity, alignment: .center)
                                }
                                .padding(.horizontal)
                                .padding(.trailing, scrollbarWidth)
                                .padding(.bottom, 8)
                                .font(defaultFont.bold())
                                .background(Palette.alternate.background)
                                
                                ScrollView {
                                    LazyVGrid(columns: columns, spacing: 10) {
                                        ForEach(data) { line in
                                            let allocations = line.allocations
                                            let allocationBalance = (line.amount * line.drCr.mult) - (allocations.reduce(0) {($0 + ($1.amount * $1.drCr.mult)) })
                                            let allocationText = (allocations.isEmpty ? "None" : (allocationBalance != 0 ? "Partial" : (allocations.count == 1 ? allocations.first?.expenseCode?.code ?? "ERROR" : "Split")))
                                            Group {
                                                Text(line.date!.toString())
                                                    .frame(maxWidth: .infinity, alignment: .center)
                                                Text(line.transType?.code ?? "???")
                                                    .frame(maxWidth: .infinity, alignment: .center)
                                                Text(line.text.capitalized)
                                                    .lineLimit(2)
                                                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                                                Text((line.drCr == .debit ? line.amount : 0).toString(places: 2, exact: true, blankIfZero: true))
                                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                                Text((line.drCr == .credit ? line.amount : 0).toString(places: 2, exact: true, blankIfZero: true))
                                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                                Text(allocationText)
                                                    .frame(maxWidth: .infinity, alignment: .center)
                                                    .foregroundColor(Palette.alternate.textColor(allocations.isEmpty ? .faint : (allocationBalance != 0 ? .strong : .theme)))
                                                HStack {
                                                    Spacer().frame(width: 10)
                                                    split(line: line, allocations: allocations)
                                                    LineAttachmentView(line: line)
                                                    if !allocations.isEmpty {
                                                        remove(line: line, allocations: allocations)
                                                    }
                                                    Spacer()
                                                }
                                            }
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                replaceAllocation(line: line, expenseCode: selectedExpenseCode)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                    .font(inputFont)
                                    .onGeometryChange(for: CGFloat.self) { proxy in
                                        proxy.size.width
                                    } action: { newWidth in
                                        bodyContentWidth = newWidth
                                    }
                                }
                                .onGeometryChange(for: CGFloat.self) { proxy in
                                    proxy.size.width
                                } action: { newWidth in
                                    scrollViewWidth = newWidth
                                }
                            }
                            .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
                            .background(Palette.alternate.background)
                        }
                        .focusable(false)
                        .frame(maxHeight: .infinity)
                        .disabled(message != "")
                    } else {
                        InsetView(title: "Statement Lines", color: Palette.alternate) {
                            if message == "" {
                                dropZone
                            } else {
                                VStack(spacing: 0) {
                                    HStack {
                                        Spacer()
                                    }
                                    Spacer()
                                }
                            }
                        }
                        .focusable(false)
                        .frame(maxHeight: .infinity)
                        .disabled(message != "")
                    }
                    Spacer().frame(height: 10)
                }
                .onAppear {
                    updateData()
                }
                if focus == .code {
                    AutoCompleteView(autoComplete: autoComplete, field: FocusField.code, selected: $selected, bridge: bridge, codeWidth: 110, width: 350, data: $expenseCodeData, valid: selectedExpenseCode != nil, cornerRadius: 10)
                }
            }
        }
        .sheet(item: $splitLine, onDismiss: { }) { line in
            LineSplitView(line: line)
        }
        .onTapGesture {
            showSearchValues = false
        }
    }
    
    func onChange() {
        let allocated = data.map{$0.allocated}
        if statement.saveMessage != "" {
            status = "Invalid"
        } else if allocated.isEmpty {
            status = "Not imported"
        } else if allocated.contains(false) {
            if allocated.contains(true) {
                status = "Partially allocated"
            } else {
                status = "Unallocated"
            }
        } else {
            status = "Fully Allocated"
        }
    }
    
    func updateData() {
        data = statement.lines.map{StatementLineExtension($0, onChange: onChange)}.filter { $0.statement == statement }
        onChange()
    }
    
    var dropZone: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer().frame(width: 50)
                VStack {
                    Spacer().frame(height: 20)
                    ZStack {
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .foregroundColor(dropZoneEntered ? Palette.contrastTile.background : Palette.background.background)
                        HStack {
                            Spacer().frame(width: 50)
                            Spacer()
                            VStack {
                                Spacer()
                                Text("Drop Statement Detail CSV file here").font(bannerFont)
                                    .multilineTextAlignment(.center)
                                Spacer()
                            }
                            Spacer()
                            Spacer().frame(width: 50)
                        }
                        .overlay(RoundedRectangle(cornerRadius: 30)
                            .strokeBorder(style: StrokeStyle(lineWidth: 5, dash: [10, 5]))
                            .foregroundColor(Palette.gridLine))
                    }
                    .onDrop(of: uttypes, delegate: DropFiles(dropZoneEntered: $dropZoneEntered, droppedFiles: $droppedFiles))
                    Spacer().frame(height: 20)
                }
                Spacer().frame(width: 50)
            }
            .onChange(of: droppedFiles.count, initial: false) {
                if !droppedFiles.isEmpty {
                    statement.save()
                    if droppedFiles.count > 1 {
                        MessageBox.shared.show("Only one file can be dropped")
                    } else {
                        isImporting = true
                        ImportBankOfScotland.importStatementLines(droppedFiles.first!.contents, statement: statement)
                        updateData()
                    }
                    droppedFiles = []
                }
            }
        }
    }
    
    func remove(line: StatementLineExtension, allocations: [LineAllocation]) -> some View {
        Button {
            for allocation in allocations {
                allocation.remove()
            }
        } label: {
            Image(systemName: "trash.fill").foregroundColor(Palette.alternate.themeText)
        }
        
    }
    
    func split(line: StatementLineExtension, allocations: [LineAllocation]) -> some View {
        Button {
            splitLine = line
        } label: {
            Image(systemName: "square.and.pencil").foregroundColor(Palette.alternate.themeText)
        }
    }
    
    func replaceAllocation(line: StatementLineExtension, expenseCode: ExpenseCode?) {
        if let expenseCode = expenseCode, expenseCode.code != "" {
            let existing = MasterData.shared.lineAllocations.filter({$0.statementLine! == line})
            if existing.count != 1 || existing.first!.expenseCode != expenseCode {
                MessageBox.shared.show("This line is already allocated.\n\nAre you sure you want to overwrite these allocations", if: !existing.isEmpty, cancelText: "Cancel", okText: "Overwrite", okDestructive: true, okAction: {
                    for existingLine in existing {
                        existingLine.remove()
                    }
                    LineAllocation(statementLine: line.line, expenseCode: expenseCode, drCr: line.drCr, amount: line.amount, sequence: 1).insert()
                    line.updateAllocated()
                })
            }
        }
    }
    
    func backAction()->(Bool) {
        if message != "" {
            if newStatement {
                MessageBox.shared.show("Some data is not valid (\(message)).\n\nEither press Re-edit to correct the data, or press Cancel to abandon the account creation.", cancelText: "Re-edit", okText: "Cancel", okDestructive: true, okAction: {
                    dismiss()
                })
            } else {
                MessageBox.shared.show("Some data is not valid (\(message)).\n\nEither press Re-edit to correct the data, or press Cancel to undo any changes.", cancelText: "Re-edit", okText: "Cancel", okDestructive: true, okAction: {
                    statement.revert()
                    dismiss()
                })
            }
            return false
        } else {
            statement.save()
            return true
        }
    }
}

private enum Columns {
    case code
    case description
    case debit
    case credit
    case actions
    
    var title: String {
        "\(self)".capitalized
    }
    
    var width: CGFloat {
        switch self {
        case .code: 80
        case .description: 100
        case .debit: 70
        case .credit: 70
        case .actions: 100
        }
    }
}

struct LineSplitView: View {
    @Bindable var line: StatementLineExtension
    @State var original: [LineAllocation] = []
    @State var allocations: [LineAllocation] = []
    @State var selectedAllocation: LineAllocation? = nil
    @State var allocationInfo: LineAllocation? = nil
    
    @Namespace private var autoComplete
    @FocusState private var focus: FocusField?
    @State private var selectedExpenseCode: ExpenseCode? = nil
    @State private var expenseCodeData: [AutoCompleteData] = []
    @State private var selected: Int? = nil
    @State private var bridge = AutoCompleteBridge()
    @State var code: String = ""
    @State var desc: String = ""

    private var disabled: Bool {
        line.amount - total == 0
    }
    
    private var total: Float {
        allocations.reduce(0) {($0 + ($1.amount * ($1.drCr == line.drCr ? 1 : -1))) }
    }
   
    var body: some View {
        PopupStandardView("Line Split", ) {
            ZStack {
                VStack(spacing: 0) {
                    
                    Banner(title: Binding.constant("Statement Line Details"), alternateStyle: true, alternateColor: false, height: 50, backAction: backAction, escapeToDismiss: true, leftTitle: true)
                    
                    InsetView(title: "Line Details", color: Palette.alternate) {
                        HStack {
                            VStack(alignment: .leading, spacing: 0) {
                                Spacer().frame(height: 5)
                                
                                HStack {
                                    ExpenseCodeView(title: "Quick Expense Code", expenseCode: $selectedExpenseCode, expenseCodeData: $expenseCodeData, selected: $selected, disabled: disabled, autoComplete: autoComplete, bridge: bridge, width: 350, inlineTitleWidth: 160, codeWidth: 110, blankCodeMessage: (disabled ? "" : "Blank expense code"), focus: $focus, onChangeFocus: changeFocus)
                                        .opacity(disabled ? 0.5 : 1.0)
                                    Spacer()
                                }
                                
                                Spacer().frame(height: 20)
                                Leading {
                                    Input(title: "Notes", field: $line.notes, width: 350, inlineTitle: true, inlineTitleWidth: 160, cornerRadius: 10)
                                }
                                Spacer().frame(height: 20)
                                Leading {
                                    Input(title: "Payee", field: $line.payee, width: 350, inlineTitle: true, inlineTitleWidth: 160, cornerRadius: 10)
                                }
                                Spacer()
                            }
                            Spacer()
                        }
                        .frame(height: 150)
                    }
                    
                    InsetView(title: "Allocations", color: Palette.alternate) {
                        
                        VStack {
                            HStack(spacing: 5) {
                                LeadingText(Columns.code.title)
                                    .frame(width: Columns.code.width)
                                LeadingText(Columns.description.title)
                                    .frame(minWidth: Columns.description.width)
                                TrailingText(Columns.debit.title)
                                    .frame(width: Columns.debit.width)
                                TrailingText(Columns.credit.title)
                                    .frame(width: Columns.credit.width)
                                CenteredText(Columns.actions.title)
                                    .frame(width: Columns.actions.width)
                            }
                            .padding(.horizontal)
                            .font(inputTitleFont.bold())
                            
                            VStack {
                                Spacer().frame(height: 5)
                                ScrollView {
                                    LazyVGrid(columns: [GridItem(.flexible(minimum: 10))], spacing: 5) {
                                        ForEach(allocations) { allocation in
                                            HStack(spacing: 5) {
                                                LeadingText(allocation.expenseCode!.code)
                                                    .frame(width: Columns.code.width)
                                                LeadingText(allocation.expenseCode!.desc)
                                                    .frame(minWidth: Columns.description.width)
                                                TrailingText(allocation.drCr == .debit ? allocation.amount.toString(places: 2, exact: true, blankIfZero: true) : "")
                                                    .frame(width: Columns.debit.width)
                                                TrailingText(allocation.drCr == .credit ? allocation.amount.toString(places: 2, exact: true, blankIfZero: true) : "")
                                                    .frame(width: Columns.credit.width)
                                                Leading {
                                                    Spacer().frame(width: 30)
                                                    insert(before: allocation)
                                                    Spacer().frame(width: 10)
                                                    remove(allocation: allocation)
                                                }
                                                .frame(width: Columns.actions.width)
                                            }
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                selectedAllocation = allocation
                                            }
                                        }
                                        .reorderable()
                                    }
                                    .reorderContainer(for: LineAllocation.self) { difference in
                                        apply(difference)
                                    }
                                    .padding(.horizontal)
                                    .font(inputFont)
                                    HStack(spacing: 5) {
                                        LeadingText("")
                                            .frame(width: Columns.code.width)
                                        LeadingText("")
                                            .frame(minWidth: Columns.description.width)
                                        TrailingText("")
                                            .frame(width: Columns.debit.width)
                                        TrailingText("")
                                            .frame(width: Columns.credit.width)
                                        Leading {
                                            Spacer().frame(width: 30)
                                            insert(before: nil)
                                        }
                                        .frame(width: Columns.actions.width)
                                    }
                                    .padding(.horizontal)
                                    .font(inputFont)
                                    Spacer()
                                }
                            }
                            .palette(.tile)
                            .cornerRadius(8)
                            .id(line.allocations)
                            
                            VStack(spacing: 0) {
                                Spacer().frame(height: 10)
                                Leading {
                                    Display(title: "Total \(line.drCr.string) amount", field: line.amount.toString(places: 2, exact: true), leadingSpace: 30, width: 140, inlineTitleWidth: 200)
                                }
                                Spacer().frame(height: 10)
                                Leading {
                                    let textType = (line.amount == total ? ThemeTextType.normal : .strong)
                                    Display(title: "Outstanding \(line.drCr.string) amount", field: (line.amount - total).toString(places: 2, exact: true), leadingSpace: 30, width: 140, textType: textType, titleTextType: textType, inlineTitleWidth: 200)
                                }
                                Spacer().frame(height: 5)
                            }
                        }
                    }
                    .focusable(false)
                    Spacer()
                }
                if focus == .code {
                    AutoCompleteView(autoComplete: autoComplete, field: FocusField.code, selected: $selected, bridge: bridge, codeWidth: 110, width: 350, data: $expenseCodeData, valid: selectedExpenseCode != nil, cornerRadius: 10)
                }
            }
        }
        .background(Palette.background.background)
        .frame(width: 600, height: 550)
        .onAppear {
            original = MasterData.shared.lineAllocations.filter({$0.statementLine! == line})
            // Make a copy of all the allocations
            allocations = []
            for allocation in original {
                let new = LineAllocation()
                new.copy(from: allocation, copyMO: false)
                allocations.append(new)
            }
        }
        .sheet(item: $selectedAllocation, onDismiss: {
            // Remove any incomplete
            allocations.removeAll(where: {$0.expenseCode == nil || $0.expenseCode!.code == "" || $0.amount == 0 })
        }) { selectedAllocation in
            AllocationView(allocation: selectedAllocation)
        }
        .focusEffectDisabled()
    }
    
    private func changeFocus(leaving: FocusField?, entering: FocusField?) {
        if leaving == .code && (selectedExpenseCode?.code ?? "" != "") {
            createQuickAllocation(line: line, expenseCode: selectedExpenseCode!, drCr: line.drCr, amount: line.amount - total)
            Utility.mainThread {
                bridge.onSelect?("")
            }
        }
    }
    
    private func createQuickAllocation(line: StatementLineExtension, expenseCode: ExpenseCode, drCr: DebitCreditType, amount: Float) {
        let allocation = LineAllocation(statementLine: line.line, expenseCode: expenseCode, drCr: drCr, amount: amount, sequence: line.allocations.map({$0.sequence}).max() ?? 1)
        allocations.append(allocation)
    }
    
    private func apply(_ difference: ReorderDifference<UUID, ReorderableSingleCollectionIdentifier>) {
        if let sourceId = difference.sources.first, difference.sources.count == 1 {
            let destinationIndex: Int
            switch difference.destination.position {
            case .before(let destinationId):
                destinationIndex = allocations.firstIndex(where: {$0.id == destinationId}) ?? allocations.endIndex
            case .end:
                destinationIndex = allocations.endIndex
            }
            if let sourceIndex = allocations.firstIndex(where: {$0.id == sourceId}) {
                allocations.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: destinationIndex)
                // Update sequences
                var sequence = 0
                for allocation in allocations {
                    allocation.sequence = sequence
                    sequence += 1
                }
            }
        }
    }
    
    func remove(allocation: LineAllocation) -> some View {
        Button {
            if let index = allocations.firstIndex(where: {$0 == allocation}) {
                allocations.remove(at: index)
                if allocations.isEmpty {
                    Utility.mainThread {
                        focus = .code
                    }
                }
            }
        } label: {
            Image(systemName: "minus")
                .frame(width: 12, height: 12)
                .foregroundColor(Palette.alternate.themeText)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(width: 12)
    }
    
    func insert(before: LineAllocation?) -> some View {
        Button {
            let index = allocations.firstIndex(where: {$0 == before}) ?? allocations.endIndex
            let new = LineAllocation(statementLine: line.line, expenseCode: ExpenseCode(code: "", desc: "Click to select expense code"), drCr: line.drCr, amount: line.amount - total)
            allocations.insert(new, at: index)
            selectedAllocation = new
        } label: {
            Image(systemName: "plus")
                .frame(width: 12, height: 12)
                .foregroundColor(Palette.alternate.themeText)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(width: 12)
    }
    
    func backAction()->(Bool) {
        // Remove old state
        for allocation in original {
            allocation.remove()
        }
        // Insert new
        for allocation in allocations {
            allocation.save()
        }
        
        line.updateAllocated()
        line.line.save()
        
        return true
    }
}

struct AllocationView: View {
    @Environment(\.dismiss) var dismiss
    @Bindable var allocation: LineAllocation
    
    @Namespace private var autoComplete
    @FocusState private var focus: FocusField?
    @State private var selectedExpenseCode: ExpenseCode? = nil
    @State private var expenseCodeData: [AutoCompleteData] = []
    @State private var selected: Int? = nil
    @State private var bridge = AutoCompleteBridge()
    @State var code: String = ""
    @State var desc: String = ""
    
    var body: some View {
        
        PopupStandardView("Line Split", slideInId: UUID()) {
            ZStack {
                VStack(alignment: .leading, spacing: 0) {
                    
                    Banner(title: Binding.constant("Allocation"), alternateStyle: true, alternateColor: false, height: 50, backAction: backAction, escapeToDismiss: true, leftTitle: true)
                    
                    Spacer().frame(height: 20)
                    
                    HStack {
                        ExpenseCodeView(expenseCode: $selectedExpenseCode, expenseCodeData: $expenseCodeData, selected: $selected, autoComplete: autoComplete, bridge: bridge, width: 350, inlineTitleWidth: 110, codeWidth: 110, focus: $focus)
                        Spacer()
                    }
                    
                    Spacer().frame(height: 20)
                    
                    HStack {
                        HStack {
                            Spacer().frame(width: 10)
                            Text("Allocation type")
                            Spacer()
                        }.frame(width: 110)
                        HStack {
                            InputSegmented(options: [("Debit", DebitCreditType.debit), ("Credit", DebitCreditType.credit)], selection: $allocation.drCr)
                            Spacer()
                        }
                        .pickerStyle(.segmented)
                        .cornerRadius(10)
                        Spacer()
                    }
                    .focusable(false)
                    
                    Spacer().frame(height: 20)
                    
                    HStack {
                        InputFloat(title: "Amount", field: $allocation.amount, width: 100, places: 2, maxCharacters: 10, inlineTitle: true, inlineTitleWidth: 110, focus: $focus, focusValue: FocusField.amount)
                        Spacer()
                    }
                    
                    Spacer()
                    
                }
                .background(Palette.alternate.background)
                
                if focus == .code {
                    AutoCompleteView(autoComplete: autoComplete, field: FocusField.code, selected: $selected, bridge: bridge, codeWidth: 110, width: 350, data: $expenseCodeData, valid: selectedExpenseCode != nil, cornerRadius: 10)
                }
            }
            .onAppear {
                selectedExpenseCode = allocation.expenseCode
            }
        }
        .frame(width: 500, height: 400)
    }
    
    func backAction()->(Bool) {
        if (selectedExpenseCode?.code ?? "") == "" || allocation.amount == 0 {
                MessageBox.shared.show("The expense code must be non-blank and the amount must be non-zero.\n\nEither press Re-edit to correct the data, or press Cancel to undo any changes.", cancelText: "Re-edit", okText: "Cancel", okDestructive: true, okAction: {
                    dismiss()
                })
            return false
        } else {
            allocation.expenseCode = selectedExpenseCode
            return true
        }
    }
}

struct Combined : Identifiable {
    var expenseCode: ExpenseCode?
    var section: String?
    var id: UUID
    
    init(expenseCode: ExpenseCode? = nil, section: String? = nil) {
        self.expenseCode = expenseCode
        self.section = section
        id = expenseCode?.id ?? UUID()
    }
    
    static var list: [Combined] {
        var result: [Combined] = []
        let codes = MasterData.shared.expenseCodes.sorted(by: {($0.expenseSection?.sequence ?? 0) < ($1.expenseSection?.sequence ?? 0) || (($0.expenseSection?.sequence ?? 0) == ($1.expenseSection?.sequence ?? 0) && $0.sequence < $1.sequence)})
        var lastId: UUID? = nil
        for code in codes {
            if let sectionId = code.expenseSection?.id, lastId != sectionId {
                result.append(Combined(section: code.expenseSection!.desc))
                lastId = sectionId
            }
            result.append(Combined(expenseCode: code))
        }
        return result
    }
}

struct LineAttachmentView: View {
    @Bindable var line: StatementLineExtension
    
    @State var actionAttachmentLine: StatementLineExtension? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            if line.attachmentUrl != nil {
                Button {
                    actionAttachmentLine = line
                } label: {
                    Image("paperclip.badge.eye")
                        .foregroundStyle(.black, Palette.inset.themeText)
                }
            } else {
                Button {
                    findFile(completion: { (url, securityBookmark) in
                        Utility.mainThread {
                            line.securityBookmark = securityBookmark
                            line.attachmentUrl = url.absoluteString
                            line.line.save()
                        }
                    })
                } label: {
                    Image("paperclip.badge.plus")
                        .foregroundStyle(.green, Palette.inset.themeText)
                }
            }
        }
        .popover(item: $actionAttachmentLine, arrowEdge: .top) { line in
            AttachmentActionMenu(line: line, actionAttachmentLine: $actionAttachmentLine)
        }
    }
    
    private func findFile(relativeTo: URL? = nil,completion: @escaping (URL, Data)->()) {
#if canImport(AppKit)
        let openPanel = NSOpenPanel()
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.canCreateDirectories = false
        openPanel.canChooseFiles = true
        openPanel.prompt = "Select target"
        openPanel.level = .floating
        openPanel.begin { result in
            if result == .OK {
                if !openPanel.urls.isEmpty {
                    let url = openPanel.urls[0]
                    do {
                        let data = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: relativeTo)
                        completion(url, data)
                    } catch {
                        // Ignore error
                        print(error.localizedDescription)
                    }
                }
            }
        }
#endif
    }
}

private struct AttachmentActionMenu : View {
    @Bindable var line: StatementLineExtension
    @Binding var actionAttachmentLine: StatementLineExtension?
    
    var body: some View {
        VStack(spacing: 0) {
            Middle(height: 35) {
                CenteredText("Actions")
            }
            .palette(.banner)
            HStack {
                VStack(spacing: 0) {
                    Middle {
                        Leading {
                            Spacer().frame(width: 30)
                            Button { showAttachment(line: line) } label: { LeadingText("View attachment") }
                        }
                    }
                    .frame(height: 30)
                    Separator(padding: false)
                    Middle {
                        Leading {
                            Spacer().frame(width: 30)
                            Button { removeAttachment(line: line) } label: { LeadingText("Remove attachment") }
                        }
                    }
                    .frame(height: 30)
                    Separator(padding: false)
                }
            }
            Spacer()
        }
        .frame(width: 180)
        .buttonStyle(.plain)
        .palette(.background)
    }
    
    private func showAttachment(line: StatementLineExtension) {
#if os(macOS)
        // Shortcut to a local file
        var isStale: Bool = false
        do {
            let url = try URL(resolvingBookmarkData: line.securityBookmark!, options: .withSecurityScope, bookmarkDataIsStale: &isStale)
            if url.startAccessingSecurityScopedResource() {
                NSWorkspace.shared.open(url)
            }
            url.stopAccessingSecurityScopedResource()
        } catch {
            return
        }
#endif
        actionAttachmentLine = nil
    }
    
    private func removeAttachment(line: StatementLineExtension) {
        line.securityBookmark = nil
        line.attachmentUrl = nil
        line.line.save()
        actionAttachmentLine = nil
    }
}


struct ExpenseCodeView : View {
    var title = "Expense Code"

    @Binding var expenseCode: ExpenseCode?
    @Binding var expenseCodeData: [AutoCompleteData]
    @Binding var selected: Int?
    var disabled: Bool = false
    var autoComplete: Namespace.ID
    @State var bridge = AutoCompleteBridge()
    var leadingSpace: CGFloat = 10
    var width: CGFloat
    var inlineTitleWidth: CGFloat
    var codeWidth: CGFloat
    var blankCodeMessage = "Enter expense code"
    var focus: FocusState<FocusField?>.Binding
    var blockForwardFocus: Bool = false
    var onChangeFocus: ((FocusField?,FocusField?)->())? = nil
    
    @State var forceDropdown = false
    @State var code: String = ""
    @State var desc: String = ""
    
    var body: some View {
        let detectKeys = AutoComplete.detectKeys.union([.tab])
        HStack(spacing: 0) {
            Input(title: title, field: $code, desc: $desc, descOffset: codeWidth, width: width, padding: 12, inlineTitle: true, inlineTitleWidth: inlineTitleWidth, cornerRadius: 10, autoCorrect: false, isEnabled: !disabled, focus: focus, focusValue: FocusField.code, pickerAction: pickerAction, pickerDisabled: pickerDisabled, onKeyPress: expenseCodeKeyPress, detectKeys: detectKeys, onChange: { newValue in
                    set(expenseCode: newValue)
                    expenseCodeData = getExpenseCodeList()
            })
            .matchedGeometryEffect(id:  FocusField.code, in: autoComplete, anchor: .bottomTrailing)
            .onChange(of: focus.wrappedValue) { (oldValue, newValue) in
                changeFocus(leaving: oldValue, entering: newValue)
            }
            .focused(focus, equals: .code)
        }
        .onAppear {
            set(expenseCode: expenseCode?.code ?? "")
            bridge.onSelect = { chosen in
                Task { @MainActor in
                    code = chosen
                    await Task.yield()
                }
            }
        }
        .frame(width: width + inlineTitleWidth + leadingSpace, alignment: .leading)
    }
    
    private func pickerAction() {
        focus.wrappedValue = FocusField.code
        forceDropdown.toggle()
        expenseCodeData = getExpenseCodeList()
    }
    
    private func pickerDisabled() -> Bool {
        (code != "")
    }
    
    private func changeFocus(leaving: FocusField?, entering: FocusField?) {
        forceDropdown = false
        let listSelected = selected
        switch leaving {
        case .code:
            let list = getExpenseCodeList()
            if list.count == 1 || (list.count > 0 && listSelected != nil) {
                set(expenseCode: (list[listSelected ?? 0].code))
            } else if expenseCode == nil {
                set(expenseCode: "")
            }
        default:
            break
        }
        onChangeFocus?(leaving, entering)
    }
    
    private func set(expenseCode newValue: String) {
        let newExpenseCode = ExpenseCode.expenseCode(code: newValue, caseless: true)
        if expenseCode != newExpenseCode {
            expenseCode = newExpenseCode
        }
        code = newValue
        desc = expenseCode?.desc ?? (code == "" ? blankCodeMessage : "Invalid expense code")
    }
    
    private func expenseCodeKeyPress(_ press: KeyPress) -> (KeyPress.Result, String?) {
        switch press.key {
        case .tab:
            // Don't move out of field when Tab
            let isShift = press.modifiers.contains(.shift)
            if blockForwardFocus && !isShift {
                // Simulate leaving field but then don't
                changeFocus(leaving: FocusField.code, entering: nil)
                return (.handled, code)
            } else {
                return (.ignored, nil)
            }
        default:
            let handled = AutoComplete.onKeyPress(press, selected: $selected, maxSelected: expenseCodeData.count) {
                set(expenseCode: expenseCodeData[selected!].code)
            }
            return (handled, nil)
        }
    }
    
    private func getExpenseCodeList() -> [AutoCompleteData] {
        selected = nil
        if code != "" || forceDropdown {
            return MasterData.shared.expenseCodes
                .filter({ (code == "" && forceDropdown) ? true : Utility.wordSearch(for: code.trim(), in: "\($0.code) \($0.desc) \($0.export)")
                    && !$0.retired})
                .sorted(by: {$0.code < $1.code}).enumerated()
                .map({ (index, element) in
                    AutoCompleteData(index: index, code: element.code, desc: element.desc)})
        } else {
            return []
        }
    }
}
