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
                Banner(title: Binding.constant("Export Allocations"), escapeToDismiss: true, leftTitle: true, menuId: id)
                InsetView(title: "Statement Date Range", color: Palette.alternate) {
                    HStack(alignment: .top) {
                        Spacer().frame(width: 30)
                        VStack(spacing: 0) {
                            Spacer()
                            HStack(alignment: .top) {
                                VStack(spacing: 0) {
                                    InputDate(title: "From statement date", titleWidth: 160, date: $fromDate) { newValue in
                                        buildAccounts()
                                    }
                                    Spacer().frame(height: 20)
                                    InputDate(title: "To statement date", titleWidth: 160, date: $toDate)  { newValue in
                                        buildAccounts()
                                    }
                                }
                                Spacer().frame(width: 100)
                                Button {
                                    Write.statements(exportBankAccounts.flatMap({$0.statements}).filter({$0.include}).map{$0.statement})
                                } label: {
                                    Text("Export Allocations")
                                        .font(defaultFont)
                                        .contentShape(Rectangle())
                                        .frame(width: 200, height: 40)
                                        .palette(.highlightButton)
                                        .cornerRadius(10)
                                }
                                .disabled(!canProcess)
                            }
                            Spacer()
                        }
                        Spacer()
                    }
                    .frame(height: 110)
                }
                Spacer().frame(height: 10)
                InsetView(title: "Statement Selection", color: Palette.alternate) {
                    if exportBankAccounts.isEmpty {
                        MiddleCenteredText(text: "No statements are available for these dates").font(defaultFont)
                    } else {
                        ScrollView {
                            Spacer().frame(height: 8)
                            ForEach(exportBankAccounts) { exportBankAccount in
                                @Bindable var bindableAccount = exportBankAccount
                                VStack(spacing: 0) {
                                    HStack(alignment: .center) {
                                        Spacer().frame(width: 20)
                                        InputToggle(field: $bindableAccount.include, text: bindableAccount.bankAccount.desc, color: Palette.alternate, textType: exportBankAccount.faint ? .faint : .normal, disabled: Binding.constant(false)) { newValue in
                                            mirrorStatements(exportBankAccount)
                                        }
                                        Spacer()
                                    }
                                    Spacer().frame(height: 8)
                                    ForEach(exportBankAccount.statements) { exportStatement in
                                        @Bindable var bindableStatement = exportStatement
                                        HStack(alignment: .center) {
                                            Spacer().frame(width: 50)
                                            InputToggle(field: $bindableStatement.include, text: exportStatement.statement.desc, color: Palette.alternate, disabled: Binding.constant(false)) { _ in
                                                exportBankAccount.checkStatements()
                                                updateCanProcess()
                                            }
                                            Spacer()
                                        }
                                        Spacer().frame(height: 8)
                                    }
                                }
                                .font(inputFont)
                            }
                        }
                    }
                }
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
