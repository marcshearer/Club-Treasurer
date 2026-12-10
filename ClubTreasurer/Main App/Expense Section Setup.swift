//
//  Expense Section Setup View.swift
//  Club Treasurer
//
//  Created by Marc Shearer on 24/11/2026
//

import SwiftUI

struct ExpenseSectionSetupView: View {
    @State private var title = "Expense Sections"
    @State var selected = ExpenseSection()
    @State private var canUndo = false
    @State private var canRedo = false
    @FocusState var focus: FocusField?
    @State var moveSelected: MoveOption?
    
    var body: some View {
        StandardView("ExpenseSection") {
            VStack(spacing: 0) {
                Banner(title: $title, bottomSpace: false, back: true, backEnabled: { return selected.saveMessage == "" }, backAction: backAction, optionMode: .buttons, options: UndoManager.undoBannerOptions(canUndo: $canUndo, canRedo: $canRedo))
                DoubleColumnView {
                    ExpenseSectionSelectionView(selected: selected, changeSelected: changeSelection, removeSelected: removeSelection, moveSelected: $moveSelected, addExpenseSection: addExpenseSection, focus: $focus)
                        .focusable(false)
                } rightView: {
                    ExpenseSectionDetailView(selected: selected, removeSelected: removeSelection, moveSelected: $moveSelected, focus: $focus)
                }
            }
            .undoManager(canUndo: $canUndo, canRedo: $canRedo)
        }
        .onAppear {
            if let first = MasterData.shared.expenseSections.first {
                selected.copy(from: first)
            }
        }
        .onDisappear {
            save(expenseSection: selected)
        }
    }
    
    func backAction() -> Bool {
        changeSelection(newExpenseSection: ExpenseSection())
        return true
    }
    
    func changeSelection(newExpenseSection: ExpenseSection) {
        if selected.saveMessage == "" {
            save(expenseSection: selected)
        }
        if newExpenseSection.saveMessage == "" {
            selected.copy(from: newExpenseSection)
        }
        focus = nil
        focus = .code
        UndoManager.clearActions()
    }
    
    func removeSelection(removeExpenseSection: ExpenseSection) {
        if selected.isNew {
            // Just get rid of it if it has never been saved
            selected.copy(from: MasterData.shared.expenseSections.first!)
        } else {
            // If it is not used in an Expense Code go ahead and delete it
            let isUsed = MasterData.shared.expenseCodes.contains(where: {$0.expenseSection?.id == removeExpenseSection.id})
            if !isUsed {
                MessageBox.shared.show("This will delete the expense section permanently. Are you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                    if let expenseSection = ExpenseSection.expenseSection(id: removeExpenseSection.expenseSectionId) {
                        expenseSection.remove()
                    }
                    selected.copy(from: MasterData.shared.expenseSections.first!)
                })
            } else {
                // It is used - retire it by setting the flag and moving it to the bottom of the list
                MessageBox.shared.show("As this expense section is used in expense codes it cannot be deleted. Instead it will be marked as retired. Are you sure you want to do this?", cancelText: "Cancel", okText: "Retire", okAction: {
                    selected.retired = true
                    save(expenseSection: selected)
                    moveSelected = .toEnd
                })
            }
        }
    }

    func addExpenseSection() {
        save(expenseSection: selected)
        selected.copy(from: ExpenseSection())
        selected.sequence = min(Int(Int16.max), MasterData.shared.expenseSections.last!.sequence + 1)
    }
    
    func save(expenseSection: ExpenseSection) {
        if let master = ExpenseSection.expenseSection(id: expenseSection.expenseSectionId) {
            master.copy(from: expenseSection, copyMO: false)
            master.save()
        } else {
            let master = ExpenseSection()
            master.copy(from: expenseSection)
            master.insert()
        }
    }
}

struct ExpenseSectionSelectionView : View {
    @Bindable var selected: ExpenseSection
    @State var changeSelected: (ExpenseSection)->()
    @State var removeSelected: (ExpenseSection)->()
    @Binding var moveSelected: MoveOption?
    @State var addExpenseSection: ()->()
    @State var expenseSections: [ExpenseSection] = []
    var focus: FocusState<FocusField?>.Binding
    
    
    var body: some View {
        let disabled = selected.saveMessage != ""
        
        VStack(spacing: 0) {
            Text(selected.saveMessage)
            HStack {
                List {
                    ForEach(expenseSections) { expenseSection in
                        let thisSelected = (selected.id == expenseSection.id)
                        let color = (thisSelected ? Palette.tile : Palette.background)
                        VStack(alignment: .leading) {
                            Spacer().frame(height: 16)
                            HStack {
                                Spacer().frame(width: 10)
                                LeadingText((expenseSection.code == "" ? "<Blank>" : expenseSection.code))
                                    .font(.title2).frame(width: 90)
                                LeadingText(expenseSection.desc)
                                    .font(.title2)
                                    .lineLimit(1)
                                Spacer()
                            }
                            Spacer().frame(height: 16)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            changeSelected(expenseSection)
                        }
                        .background(Rectangle().fill(color.background))
                        .foregroundColor((expenseSection.retired ? color.faintText : color.text).opacity(disabled ? 0.3 : 1.0))
                        .cornerRadius(10)
                    }
                    .onMove { (indexSet, toIndex) in
                        if let index = indexSet.first {
                            changeSelected(expenseSections[index])
                        }
                        moveExpenseSections(from: indexSet, to: toIndex)
                    }
                }
                .focusable(false)
                .listStyle(.inset)
                Spacer()
            }
            .disabled(disabled)
            Spacer()
            Separator(direction: .horizontal, thickness: 2.0, color: Palette.banner.background)
            ToolbarView(canAdd: {selected.saveMessage == ""}, canRemove: {selected.isNew || MasterData.shared.expenseSections.count > 1}, addAction: addExpenseSection, removeAction: {
                removeSelected(selected)
            })
        }
        .background(Palette.background.background)
        .onAppear {
            expenseSections = MasterData.shared.expenseSections.sorted(by: {$0.sequence < $1.sequence})
        }
        .onChange(of: moveSelected) { _, to in
            if let to {
                move(selected: to)
                moveSelected = nil
            }
        }
    }
    
    func move(selected to: MoveOption) {
        var toIndex: Int
        switch to {
        case .beforeRetired:
            toIndex = expenseSections.firstIndex(where: {$0.retired}) ?? expenseSections.endIndex
        case .toEnd:
            toIndex = expenseSections.map{$0.sequence}.max() ?? 1
        }
        if let fromIndex = expenseSections.firstIndex(where: {$0.id == selected.id}) {
            moveExpenseSections(from: IndexSet(integer: fromIndex), to: toIndex)
        }
    }
        
    func moveExpenseSections(from: IndexSet, to: Int) {
        expenseSections.move(fromOffsets: from, toOffset: to)
        ExpenseSection.updateSequenceOrder(expenseSections: expenseSections)
        if let updatedSelected = expenseSections.first(where: {$0.id == selected.id}) {
            selected.sequence = updatedSelected.sequence
        }
    }
}
    

struct ExpenseSectionDetailView : View {
    @Bindable var selected: ExpenseSection
    @State var removeSelected: (ExpenseSection)->()
    @Binding var moveSelected: MoveOption?
    var focus: FocusState<FocusField?>.Binding
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(spacing: 0) {
                    
                    InsetView(title: "Expense Section Details", color: Palette.alternate) {
                        VStack(spacing: 0) {
                            
                            Input(title: "Name", field: $selected.code, height: 35, inlineTitle: true, inlineTitleWidth: 100, cornerRadius: 10, focus: focus, focusValue: .code)
                            
                            Spacer().frame(height: 20)
                            
                            Input(title: "Description", field: $selected.desc, height: 35, inlineTitle: true, inlineTitleWidth: 100, cornerRadius: 10, focus: focus)
                            
                            if selected.managedObject == nil && selected.saveMessage != "" {
                                
                                Spacer().frame(height: 40)
                                
                                Separator(padding: true, color: Palette.banner.background)
                                
                                Spacer().frame(height: 20)
                                VStack {
                                    Text("This newly created expense section is invalid (\(selected.saveMessage))")
                                    Text("Either correct it or click 'Abandon'")
                                }
                                .font(inputTitleFont)
                                
                                Spacer().frame(height: 20)
                                
                                Button {
                                    // Remove created expense section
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
                                Text("This expense section has been marked as retired")
                                    .font(inputTitleFont)
                                
                                Spacer().frame(height: 20)
                                
                                Button {
                                    // Remove retired flag and resequence above all other retired expenseSections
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
    }
}
