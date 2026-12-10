//
//  Expense Code Setup View.swift
//  Club Treasurer
//
//  Created by Marc Shearer on 24/11/2026
//

import SwiftUI

enum FocusField : Hashable, Equatable {
    case code
    case desc
    case notes
    case amount
    case export
    case other
    
    var string: String {
        "\(self)".capitalized
    }
}

struct ExpenseCodeSetupView: View {
    @State private var title = "Expense Codes"
    @State var selected = ExpenseCode()
    @State private var canUndo = false
    @State private var canRedo = false
    @FocusState var focus: FocusField?
    @State var moveSelected: MoveOption?

    var body: some View {
        StandardView("ExpenseCode") {
            VStack(spacing: 0) {
                Banner(title: $title, bottomSpace: false, back: true, backEnabled: { return selected.saveMessage == "" }, backAction: backAction, optionMode: .buttons, options: UndoManager.undoBannerOptions(canUndo: $canUndo, canRedo: $canRedo))
                DoubleColumnView {
                    ExpenseCodeSelectionView(selected: selected, changeSelected: changeSelection, removeSelected: removeSelection, moveSelected: $moveSelected, addExpenseCode: addExpenseCode, focus: $focus)
                        .focusable(false)
                } rightView: {
                    ExpenseCodeDetailView(selected: selected, removeSelected: removeSelection, moveSelected: $moveSelected, focus: $focus)
                }
            }
            .undoManager(canUndo: $canUndo, canRedo: $canRedo)
        }
        .onAppear {
            selected.copy(from: MasterData.shared.expenseCodes.first!)
        }
        .onDisappear {
            save(expenseCode: selected)
        }
    }
    
    func backAction() -> Bool {
        changeSelection(newExpenseCode: ExpenseCode())
        return true
    }
    
    func changeSelection(newExpenseCode: ExpenseCode) {
        if selected.saveMessage == "" {
            save(expenseCode: selected)
        }
        if newExpenseCode.saveMessage == "" {
            selected.copy(from: newExpenseCode)
        }
        focus = nil
        focus = .code
        UndoManager.clearActions()
    }
    
    func removeSelection(removeExpenseCode: ExpenseCode) {
        if selected.isNew {
            // Just get rid of it if it has never been saved
            selected.copy(from: MasterData.shared.expenseCodes.first!)
        } else {
            // If it is not used in a line allocation go ahead and delete it
            let isUsed = MasterData.shared.lineAllocations.contains(where: {$0.expenseCode?.id == removeExpenseCode.id})
            if !isUsed {
                MessageBox.shared.show("This will delete the expense code permanently. Are you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                    if let expenseCode = ExpenseCode.expenseCode(id: removeExpenseCode.expenseCodeId) {
                        expenseCode.remove()
                    }
                    selected.copy(from: MasterData.shared.expenseCodes.first!)
                })
            } else {
                // It is used - retire it by setting the flag and moving it to the bottom of the list
                MessageBox.shared.show("As this expense code is used in line allocations it cannot be deleted. Instead it will be marked as retired. Are you sure you want to do this?", cancelText: "Cancel", okText: "Retire", okAction: {
                    selected.retired = true
                    save(expenseCode: selected)
                    moveSelected = .toEnd
                })
            }
        }
    }

    func addExpenseCode() {
        save(expenseCode: selected)
        selected.copy(from: ExpenseCode())
        selected.sequence = min(Int(Int16.max), MasterData.shared.expenseCodes.last!.sequence + 1)
    }
    
    func save(expenseCode: ExpenseCode) {
        if let master = ExpenseCode.expenseCode(id: expenseCode.expenseCodeId) {
            master.copy(from: expenseCode, copyMO: false)
            master.save()
        } else {
            let master = ExpenseCode()
            master.copy(from: expenseCode)
            master.insert()
        }
    }
}

struct ExpenseCodeSelectionView : View {
    @Bindable var selected: ExpenseCode
    @State var changeSelected: (ExpenseCode)->()
    @State var removeSelected: (ExpenseCode)->()
    @Binding var moveSelected: MoveOption?
    @State var addExpenseCode: ()->()
    @State var expenseCodes: [ExpenseCode] = []
    var focus: FocusState<FocusField?>.Binding
    
    var body: some View {
        let disabled = selected.saveMessage != ""
        
        VStack(spacing: 0) {
            HStack {
                List {
                    ForEach(expenseCodes) { expenseCode in
                        let thisSelected = (selected.id == expenseCode.id)
                        let color = (thisSelected ? Palette.tile : Palette.background)
                        VStack {
                            Spacer().frame(height: 16)
                            HStack {
                                Spacer().frame(width: 10)
                                LeadingText((expenseCode.code == "" ? "<Blank>" : expenseCode.code))
                                    .font(.title2).frame(width: 90)
                                LeadingText(expenseCode.desc)
                                    .font(.title2)
                                    .lineLimit(1)
                                Spacer()
                            }
                            Spacer().frame(height: 16)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            changeSelected(expenseCode)
                        }
                        .background(Rectangle().fill(color.background))
                        .foregroundColor((expenseCode.retired ? color.faintText : color.text).opacity(disabled ? 0.3 : 1.0))
                        .cornerRadius(10)
                    }
                    .onMove(perform: { (indexSet, toIndex) in
                        if let index = indexSet.first {
                            changeSelected(expenseCodes[index])
                        }
                        moveExpenseCodes(from: indexSet, to: toIndex)
                    })
                }
                .focusable(false)
                .listStyle(.inset)
                Spacer()
            }
            .disabled(disabled)
            Spacer()
            Separator(direction: .horizontal, thickness: 2.0, color: Palette.banner.background)
            ToolbarView(canAdd: {selected.saveMessage == ""}, canRemove: {selected.isNew || MasterData.shared.expenseCodes.count > 1}, addAction: addExpenseCode, removeAction: {
                removeSelected(selected)
            })
        }
        .background(Palette.background.background)
        .onChange(of: moveSelected) { _, to in
            if let to {
                move(selected: to)
                moveSelected = nil
            }
        }
        .onAppear {
            expenseCodes = MasterData.shared.expenseCodes.sorted(by: {$0.sequence < $1.sequence})
        }
    }
    
    func move(selected to: MoveOption) {
        var toIndex: Int
        switch to {
        case .beforeRetired:
            toIndex = expenseCodes.firstIndex(where: {$0.retired}) ?? expenseCodes.endIndex
        case .toEnd:
            toIndex = expenseCodes.map{$0.sequence}.max() ?? 1
        }
        if let fromIndex = expenseCodes.firstIndex(where: {$0.id == selected.id}) {
            moveExpenseCodes(from: IndexSet(integer: fromIndex), to: toIndex)
        }
    }
        
    func moveExpenseCodes(from: IndexSet, to: Int) {
        expenseCodes.move(fromOffsets: from, toOffset: to)
        ExpenseCode.updateSequenceOrder(expenseCodes: expenseCodes)
        if let updatedSelected = expenseCodes.first(where: {$0.id == selected.id}) {
            selected.sequence = updatedSelected.sequence
        }
    }
}
    

struct ExpenseCodeDetailView : View {
    @Namespace private var namespace
    @Bindable var selected: ExpenseCode
    @State var removeSelected: (ExpenseCode)->()
    @Binding var moveSelected: MoveOption?
    @State private var showSearchValues = false
    var focus: FocusState<FocusField?>.Binding
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    VStack(spacing: 0) {
                        
                        InsetView(title: "Expense Code Details", color: Palette.alternate) {
                            VStack(alignment: .leading, spacing: 0) {
                                
                                Input(title: "Name", field: $selected.code, height: 35, inlineTitle: true, inlineTitleWidth: 120, cornerRadius: 10, focus: focus, focusValue: .code)
                                
                                Spacer().frame(height: 20)
                                
                                Input(title: "Description", field: $selected.desc, height: 35, inlineTitle: true, inlineTitleWidth: 120, cornerRadius: 10, focus: focus, focusValue: .desc)
                                
                                Spacer().frame(height: 30)
                                
                                InputInt(title: "Export code", field: $selected.export, height: 35, width: 150, maxCharacters: 6, inlineTitle: true, inlineTitleWidth: 120)
                                
                                Spacer().frame(height: 20)
                                
                                ExpenseSectionView(expenseSection: $selected.expenseSection, showSearchValues: $showSearchValues, width: 300, height: 35, inlineTitleWidth: 112, namespace: namespace)
                                
                                if selected.managedObject == nil && selected.saveMessage != "" {
                                    
                                    Spacer().frame(height: 40)
                                    
                                    Separator(padding: true, color: Palette.banner.background)
                                    
                                    Spacer().frame(height: 20)
                                    VStack {
                                        Text("This newly created expense code is invalid (\(selected.saveMessage))")
                                        Text("Either correct it or click 'Abandon'")
                                    }
                                    .font(inputTitleFont)
                                    
                                    Spacer().frame(height: 20)
                                    
                                    Button {
                                        // Remove created expense code
                                        removeSelected(selected)
                                    } label: {
                                        VStack {
                                            Spacer().frame(height: 6)
                                            HStack {
                                                Spacer().frame(width: 16)
                                                Text("Abandon")
                                                    .foregroundColor(Palette.enabledButton.text)
                                                    .font(.title2)
                                                Spacer().frame(width: 16)
                                            }
                                            Spacer().frame(height: 6)
                                        }
                                        .background(Palette.enabledButton.background)
                                        .cornerRadius(10)
                                    }
                                }
                                
                                if selected.retired {
                                    
                                    Spacer().frame(height: 40)
                                    
                                    Separator(padding: true, color: Palette.banner.background)
                                    
                                    Spacer().frame(height: 20)
                                    Text("This expense code has been marked as retired")
                                        .font(inputTitleFont)
                                    
                                    Spacer().frame(height: 20)
                                    
                                    Button {
                                        // Remove retired flag and resequence above all other retired expenseCodes
                                        selected.retired = false
                                        moveSelected = .beforeRetired
                                    } label: {
                                        VStack {
                                            Spacer().frame(height: 6)
                                            HStack {
                                                Spacer().frame(width: 16)
                                                Text("Reinstate")
                                                    .foregroundColor(Palette.enabledButton.text)
                                                    .font(.title2)
                                                Spacer().frame(width: 16)
                                            }
                                            Spacer().frame(height: 6)
                                        }
                                        .background(Palette.enabledButton.background)
                                        .cornerRadius(10)
                                    }
                                    Spacer().frame(height: 40)
                                }
                            }
                        }
                    }
                }
                Spacer()
            }
            .background(Palette.alternate.background)
            // Autocomplete window for expense code search
            ExpenseSectionResultsView(selectedExpenseSection: $selected.expenseSection, showSearchValues: $showSearchValues, namespace: namespace, showRows: 6, width: 300)
        }
    }
}

struct ExpenseSectionView : View {
    @Binding var expenseSection : ExpenseSection?
    @Binding var showSearchValues: Bool
    var width: CGFloat
    var height: CGFloat = 30
    var inlineTitleWidth: CGFloat
    var namespace: Namespace.ID
    
    var body: some View {
        HStack {
            HStack {
                HStack {
                    Spacer().frame(width: 8)
                    Text("Expense Section")
                    Spacer()
                }
                .frame(width: inlineTitleWidth)
                Spacer().frame(width: 14)
                HStack {
                    HStack {
                        Spacer().frame(width: 11)
                        Text(expenseSection?.code ?? "")
                        Spacer()
                    }
                    .frame(width: 80)
                    Text(expenseSection?.desc ?? "Click to select expense section")
                        .foregroundColor(Palette.input.textColor((expenseSection?.code ?? "") == "" ? .faint : .theme))
                    Spacer()
                }
                .frame(width: width)
                .frame(height: height)
                .background(Palette.input.background)
                .cornerRadius(10)
                .contentShape(Rectangle())
                .onTapGesture {
                    showSearchValues.toggle()
                }
                .matchedGeometryEffect(id: "ExpenseSection", in: namespace, properties: .frame, anchor: .bottomLeading, isSource: true)
            }
        }
        .frame(width: width + inlineTitleWidth + 14)
    }
}

struct ExpenseSectionResultsView : View {
    @Binding var selectedExpenseSection : ExpenseSection?
    @Binding var showSearchValues: Bool
    var namespace: Namespace.ID
    var showRows: Int = 6
    var width: CGFloat = 400
    
    var body: some View {
        
        if showSearchValues {
            let data = MasterData.shared.expenseSections.sorted(by: {$0.sequence < $1.sequence})
            HStack {
                Spacer().frame(width: 10)
                VStack(spacing: 0) {
                    ScrollViewReader { reader in
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(data) { expenseSection in
                                    let color = expenseSection == selectedExpenseSection ? Palette.autoCompleteSelected : Palette.autoComplete
                                    VStack(spacing: 0) {
                                        Spacer()
                                        HStack {
                                            Spacer().frame(width: 10)
                                            LeadingText(expenseSection.code)
                                                .frame(width: 70)
                                            Spacer().frame(width: 10)
                                            Text(expenseSection.desc)
                                                .foregroundColor(color.themeText)
                                            Spacer()
                                        }
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedExpenseSection = expenseSection
                                        showSearchValues = false
                                    }
                                    .frame(height: 25)
                                    .background(color.background)
                                    .foregroundColor(color.text)
                                    
                                }
                            }
                            .scrollTargetLayout()
                        }
                        .scrollTargetBehavior(.viewAligned)
                        .onAppear {
                            if selectedExpenseSection != nil && selectedExpenseSection!.code != "" {
                                reader.scrollTo(selectedExpenseSection!.id, anchor: .top)
                            }
                        }
                    }
                }
                .background(Palette.subtle.background)
                .clipShape(.rect(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                )
                .overlay(OpenTopRoundedBorder(cornerRadius: 10).stroke(.gray, lineWidth: 2))
                Spacer().frame(width: 10)
            }
            .frame(width: width)
            .frame(height: CGFloat(min(showRows, data.count) * 25))
            .zIndex(99)
            .matchedGeometryEffect(id: "ExpenseSection", in: namespace, properties: .frame, anchor: .topLeading, isSource: false)
        }
    }
}
