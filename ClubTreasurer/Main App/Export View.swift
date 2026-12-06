//
//  Export View.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 06/12/2026.
//

import SwiftUI

struct ExportView : View {
    
    private let id = exportViewId
    @State private var fromDate = Date.startOfYear(years: -2)!
    @State private var toDate = Date()
    
    @State private var include = false
    @State var exportBankAccounts: [ExportBankAccount] = []
    @State var canProcess : Bool = false
    
    var body: some View {
        StandardView("ExportView") {
            VStack {
                Banner(title: Binding.constant("Export Allocations"), leftTitle: true, menuId: id)
                InsetView(title: "Date Range", color: Palette.alternate) {
                    HStack {
                        Spacer().frame(width: 30)
                        InputDate(title: "From statement date", titleWidth: 160, date: $fromDate) { newValue in
                            buildAccounts()
                        }
                        Spacer().frame(width: 50)
                        InputDate(title: "To statement date", titleWidth: 140, date: $toDate)  { newValue in
                            buildAccounts()
                        }
                        
                        Spacer()
                    }
                    .frame(height: 100)
                }
                Spacer().frame(height: 10)
                InsetView(title: "Selection", color: Palette.alternate) {
                    ScrollView {
                        ForEach(exportBankAccounts) { exportBankAccount in
                            @Bindable var bindableAccount = exportBankAccount
                            VStack {
                                HStack(alignment: .center) {
                                    Spacer().frame(width: 20)
                                    InputToggle(field: $bindableAccount.include, color: Palette.alternate, textType: exportBankAccount.faint ? .faint : .normal, disabled: Binding.constant(false), inlineTitle: false) { newValue in
                                        mirrorStatements(exportBankAccount)
                                    }
                                    Spacer().frame(width: 10)
                                    LeadingText(exportBankAccount.bankAccount.desc)
                                    Spacer()
                                }
                                ForEach(exportBankAccount.statements) { exportStatement in
                                    @Bindable var bindableStatement = exportStatement
                                    HStack(alignment: .center) {
                                        Spacer().frame(width: 50)
                                        InputToggle(field: $bindableStatement.include, color: Palette.alternate, disabled: Binding.constant(false), inlineTitle: false) { _ in
                                            exportBankAccount.checkStatements()
                                            updateCanProcess()
                                        }
                                        Spacer().frame(width: 10)
                                        LeadingText(exportStatement.statement.desc)
                                        Spacer()
                                    }
                                }
                            }
                            .font(defaultFont)
                        }
                    }
                }
                MiddleCentered {
                    Button {
                        Write.statements(exportBankAccounts.flatMap({$0.statements}).filter({$0.include}).map{$0.statement})
                    } label: {
                        Text("Export Statements")
                            .font(defaultFont)
                            .contentShape(Rectangle())
                            .frame(width: 200, height: 40)
                            .palette(.highlightButton)
                            .cornerRadius(10)
                    }
                    .disabled(!canProcess)
                }
                .frame(height: 60)
                Spacer().frame(height: 10)
            }
        }
        .onAppear {
            buildAccounts()
        }
    }
    
    func buildAccounts() {
        exportBankAccounts.removeAll()
        for bankAccount in MyApp.bankAccounts {
            var statements: [Statement] = []
            for statement in bankAccount.statements {
                if statement.statementDate >= fromDate && statement.statementDate <= toDate {
                    statements.append(statement)
                }
            }
            if !statements.isEmpty {
                let exportBankAccount = ExportBankAccount(bankAccount: bankAccount)
                for statement in statements {
                    let exportStatement = ExportStatement(statement: statement)
                    exportBankAccount.statements.append(exportStatement)
                }
                exportBankAccounts.append(exportBankAccount)
            }
        }
        updateCanProcess()
    }
    
    func updateCanProcess() {
        canProcess = exportBankAccounts.contains(where: {$0.include})
    }
    
    func mirrorStatements(_ exportBankAccount: ExportBankAccount) {
        exportBankAccount.faint = false
        for statement in exportBankAccount.statements {
            statement.include = exportBankAccount.include
        }
        updateCanProcess()
    }
}

@Observable class ExportBankAccount : Identifiable {
    var id: UUID
    var include: Bool = false
    var bankAccount: BankAccount
    var statements: [ExportStatement] = []
    var faint: Bool = false
    
    init(bankAccount: BankAccount) {
        self.id = bankAccount.id
        self.bankAccount = bankAccount
    }
    
    func checkStatements() {
        var includeStatements: Bool? = nil
        faint = false
        for statement in statements {
            if includeStatements == nil {
                includeStatements = statement.include
            } else {
                if includeStatements != statement.include {
                    self.include = true
                    faint = true
                }
            }
        }
        if !faint, let includeStatements = includeStatements {
            include = includeStatements
        }
    }
}

@Observable class ExportStatement : Identifiable {
    var id: UUID
    var include: Bool = false
    var statement: Statement
    
    init(statement: Statement) {
        self.id = statement.id
        self.statement = statement
    }
}
