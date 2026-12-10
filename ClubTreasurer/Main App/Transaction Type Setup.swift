//
//  Transaction Type Setup View.swift
//  Club Treasurer
//
//  Created by Marc Shearer on 24/11/2026
//

import SwiftUI


struct TransTypeSetupView: View {
    @State private var title = "Transaction Types"
    @State var selected = TransType()
    @State private var canUndo = false
    @State private var canRedo = false
    @FocusState var focus: FocusField?
    @State var moveSelected: MoveOption?

    var body: some View {
        StandardView("TransType") {
            VStack(spacing: 0) {
                Banner(title: $title, bottomSpace: false, back: true, backEnabled: { return selected.saveMessage == "" }, backAction: backAction, optionMode: .buttons, options: UndoManager.undoBannerOptions(canUndo: $canUndo, canRedo: $canRedo))
                DoubleColumnView {
                    TransTypeSelectionView(selected: selected, changeSelected: changeSelection, removeSelected: removeSelection, moveSelected: $moveSelected, addTransType: addTransType, focus: $focus)
                        .focusable(false)
                } rightView: {
                    TransTypeDetailView(selected: selected, removeSelected: removeSelection, moveSelected: $moveSelected, focus: $focus)
                }
            }
            .undoManager(canUndo: $canUndo, canRedo: $canRedo)
        }
        .onAppear {
            selected.copy(from: TransType.masterData.first!)
        }
        .onDisappear {
            save(transType: selected)
        }
    }
    
    func backAction() -> Bool {
        changeSelection(newTransType: TransType())
        return true
    }
    
    func changeSelection(newTransType: TransType) {
        if selected.saveMessage == "" {
            save(transType: selected)
        }
        if newTransType.saveMessage == "" {
            selected.copy(from: newTransType)
        }
        focus = nil
        focus = .code
        UndoManager.clearActions()
    }
    
    func removeSelection(removeTransType: TransType) {
        if selected.isNew {
            // Just get rid of it if it has never been saved
            selected.copy(from: TransType.masterData.first!)
        } else {
            // If it is not used in a line allocation go ahead and delete it
            let isUsed = MasterData.shared.statementLines.contains(where: {$0.transType?.id == removeTransType.id})
            if !isUsed {
                MessageBox.shared.show("This will delete the transaction type permanently. Are you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                    if let transType = TransType.transType(id: removeTransType.transTypeId) {
                        transType.remove()
                    }
                    selected.copy(from: TransType.masterData.first!)
                })
            } else {
                // It is used - retire it by setting the flag and moving it to the bottom of the list
                MessageBox.shared.show("As this transaction type is used in statement lines it cannot be deleted. Instead it will be marked as retired. Are you sure you want to do this?", cancelText: "Cancel", okText: "Retire", okAction: {
                    selected.retired = true
                    save(transType: selected)
                    moveSelected = .toEnd
                })
            }
        }
    }

    func addTransType() {
        save(transType: selected)
        selected.copy(from: TransType())
        selected.sequence = min(Int(Int16.max), TransType.masterData.filter({$0.sequence < Int16.max}).last!.sequence + 1)
    }
    
    func save(transType: TransType) {
        if let master = TransType.transType(id: transType.transTypeId) {
            master.copy(from: transType, copyMO: false)
            master.save()
        } else {
            let master = TransType()
            master.copy(from: transType)
            master.insert()
        }
    }
}

struct TransTypeSelectionView : View {
    @Bindable var selected: TransType
    @State var changeSelected: (TransType)->()
    @State var removeSelected: (TransType)->()
    @Binding var moveSelected: MoveOption?
    @State var addTransType: ()->()
    @State var transTypes: [TransType] = []
    var focus: FocusState<FocusField?>.Binding
    

    var body: some View {
        let disabled = selected.saveMessage != ""
        
        VStack(spacing: 0) {
            HStack {
                List {
                    ForEach(transTypes) { transType in
                        
                        let thisSelected = (selected.id == transType.id)
                        let color = (thisSelected ? Palette.tile : Palette.background)
                        VStack {
                            Spacer().frame(height: 16)
                            HStack {
                                Spacer().frame(width: 10)
                                Text((transType.code == "" ? "<Blank>" : transType.code))
                                    .font(.title2).frame(width: 70)
                                Text(transType.desc)
                                    .font(.title2)
                                    .lineLimit(1)
                                Spacer()
                            }
                            Spacer().frame(height: 16)
                        }
                        .background(Rectangle().fill(color.background))
                        .foregroundColor((transType.retired ? color.faintText : color.text).opacity(disabled ? 0.3 : 1.0))
                        .cornerRadius(10)
                        .onDrag({transType.itemProvider})
                        .onTapGesture {
                            changeSelected(transType)
                        }
                    }
                    .onMove { (indexSet, toIndex) in
                        if let index = indexSet.first {
                            changeSelected(transTypes[index])
                        }
                        moveTransTypes(from: indexSet, to: toIndex)
                    }
                }
                .listStyle(.inset)
                Spacer()
            }
            .disabled(disabled)
            Spacer()
            Separator(direction: .horizontal, thickness: 2.0, color: Palette.banner.background)
            ToolbarView(canAdd: {selected.saveMessage == ""}, canRemove: {selected.isNew || TransType.masterData.count > 1}, addAction: addTransType, removeAction: { removeSelected(selected)})
        }
        .background(Palette.background.background)
        .onAppear {
            transTypes = TransType.masterData.sorted(by: {$0.sequence < $1.sequence})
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
            toIndex = transTypes.firstIndex(where: {$0.retired}) ?? transTypes.endIndex
        case .toEnd:
            toIndex = transTypes.map{$0.sequence}.max() ?? 1
        }
        if let fromIndex = transTypes.firstIndex(where: {$0.id == selected.id}) {
            moveTransTypes(from: IndexSet(integer: fromIndex), to: toIndex)
        }
    }
        
    func moveTransTypes(from: IndexSet, to: Int) {
        transTypes.move(fromOffsets: from, toOffset: to)
        TransType.updateSequenceOrder(transTypes: transTypes)
        if let updatedSelected = transTypes.first(where: {$0.id == selected.id}) {
            selected.sequence = updatedSelected.sequence
        }
    }
}


struct TransTypeDetailView : View {
    @Bindable var selected: TransType
    @State var removeSelected: (TransType)->()
    @Binding var moveSelected: MoveOption?
    var focus: FocusState<FocusField?>.Binding
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(spacing: 0) {
                    
                    InsetView(title: "Transaction Type Details", color: Palette.alternate) {
                        VStack(spacing: 0) {
                            
                            Input(title: "Name", field: $selected.code, height: 35, inlineTitle: true, inlineTitleWidth: 100, cornerRadius: 10, focus: focus, focusValue: .code)
                            
                            Spacer().frame(height: 20)
                            
                            Input(title: "Description", field: $selected.desc, height: 35, inlineTitle: true, inlineTitleWidth: 100, cornerRadius: 10, focus: focus)
                            
                            if selected.managedObject == nil && selected.saveMessage != "" {
                                
                                Spacer().frame(height: 40)
                                
                                Separator(padding: true, color: Palette.banner.background)
                                
                                Spacer().frame(height: 20)
                                VStack {
                                    Text("This newly created transaction type is invalid (\(selected.saveMessage))")
                                    Text("Either correct it or click 'Abandon'")
                                }
                                .font(inputTitleFont)
                                
                                Spacer().frame(height: 20)
                                
                                Button {
                                    // Remove created transaction type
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
                                Text("This transaction type has been marked as retired")
                                    .font(inputTitleFont)
                                
                                Spacer().frame(height: 20)
                                
                                Button {
                                    // Remove retired flag and resequence above all other retired transTypes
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
