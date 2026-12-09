//
//  Statement.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 01/12/2026.
//

extension Statement {
    
    var lines: [StatementLine] {
        MasterData.shared.statementLines.filter({ $0.statement == self}).sorted(by: {StatementLine.sortOrder($0, $1)})
    }
    
    static func sortOrder(_ first: Statement, _ second: Statement) -> Bool {
        // Default is sored by statement sequence within bank sequence
        if first.bankAccount!.sequence < second.bankAccount!.sequence {
            return true
        } else if first.bankAccount!.sequence > second.bankAccount!.sequence {
            return false
        } else if first.statementDate < second.statementDate {
            return true
        } else {
            return false
        }
    }
    
    static func dateSortOrder(_ first: Statement, _ second: Statement) -> Bool {
        // Sorted by bank account sequence within statement date
        if first.statementDate < second.statementDate {
            return true
        } else if first.statementDate < second.statementDate {
            return false
        } else if first.bankAccount!.sequence < second.bankAccount!.sequence {
            return true
        } else {
            return false
        }
    }
    
    public override func saveMessage(name: String) -> String {
        switch name {
        case "desc":
            if desc == "" {
                return "Must be non-blank"
            } else if MasterData.shared.statements.contains(where: { $0.bankAccount == bankAccount && $0.desc == desc && $0 != self}) {
                return "Not unique within bank account"
            } else {
                return ""
            }
        default:
            fatalError()
        }
    }
    
    var status: String {
        let allocated = statementLines.map({allocated(line: $0)})
        if saveMessage != "" {
            return "Invalid"
        } else if allocated.isEmpty {
            return "Not imported"
        } else if allocated.contains(false) {
            if allocated.contains(true) {
                return "Partially allocated"
            } else {
                return "Unallocated"
            }
        } else {
            return "Fully Allocated"
        }
    }
    
    func allocated(line: StatementLine) -> Bool {
        let allocatedAmount = line.allocations.reduce(0) {($0 + ($1.amount * $1.drCr.mult)) }
        return (line.amount * line.drCr.mult) == allocatedAmount
    }
    
    var statementLines: [StatementLine] {
        MasterData.shared.statementLines.filter({ $0.statement == self}).sorted(by: {StatementLine.sortOrder($0,$1)})
    }
    
    func cascadeDelete() {
        for line in statementLines {
            line.cascadeDelete()
        }
        self.remove()
    }
    
    var openingBalance: Float {
        if let last = lines.last {
            return last.balance - last.signedAmount
        } else {
            return 0
        }
    }
    
    var closingBalance: Float {
        lines.first?.balance ?? 0
    }
    
    func checkAccountValues(deleting: Bool = false) -> String? {
        // In create mode check this statement relative to all the others
        // In delete mode check that there isn't a gap
        
        var messages: [String] = []
        var errors: [String] = []
        
        if !deleting {
            // Check the current statement
            let lastLineDate = lines.map({$0.date ?? statementDate}).max() ?? statementDate
            if statementDate < lastLineDate {
                messages.append("Statement date (\(statementDate.toString()) preceded last date on statement lines (\(lastLineDate.toString())) and has been updated")
                statementDate = lastLineDate
                self.save()
            }
            
            if !lines.isEmpty {
                var lastLine = lines.first!
                for (index, line) in lines.enumerated().dropFirst() {
                    if (lastLine.balance - lastLine.signedAmount - line.balance).rounded(places: 2) != 0 {
                        errors.append("Line \(index + 1) balance plus line \(index + 1) value does not equal line \(index) balance")
                    }
                    lastLine = line
                }
            }
        }
        
        if let bankAccount = bankAccount {
            let sortedStatements = bankAccount.statements.sorted(by: {Statement.dateSortOrder($0, $1)})
            if let index = sortedStatements.firstIndex(where: {$0 == self}) {
                let older = (index == sortedStatements.indices.first ? nil : sortedStatements[index - 1])
                let newer = (index == sortedStatements.indices.last ? nil : sortedStatements[index + 1])
                if deleting {
                    checkWithPrevious(bankAccount: bankAccount, older: older, newer: newer, addError: { error in errors.append(error) }, addMessage: { message in messages.append(message) })
                    checkWithNext(bankAccount: bankAccount, older: older, newer: newer, addError: { error in errors.append(error) }, addMessage: { message in messages.append(message) })
                } else {
                    checkWithPrevious(bankAccount: bankAccount, older: older, newer: self, addError: { error in errors.append(error) }, addMessage: { message in messages.append(message) })
                    checkWithNext(bankAccount: bankAccount, older: self, newer: newer, addError: { error in errors.append(error) }, addMessage: { message in messages.append(message) })
                }
            }
        }
        
        // Build error message
        var result: String?
        if !errors.isEmpty || !messages.isEmpty {
            result = "Statement \(deleting ? "deleted" : "imported") \(errors.isEmpty ? "with errors" : "successfully")\n\n"
            for error in errors {
                result! += "\(error)\n\n"
            }
            for message in messages {
                result! += "\(message)\n\n"
            }
        }
        return result
    }
    
    func checkWithPrevious(bankAccount: BankAccount, older: Statement?, newer: Statement?, addError: (String)->(), addMessage: (String)->()) {
        
        // Check opening balance
        if let newer = newer {
            if let older = older {
                // Newer should match older statement
                if older.closingBalance.rounded(places: 2) != newer.openingBalance.rounded(places: 2) {
                    addError("Opening balance (\(newer.openingBalance.toString(places: 2, exact: true))) does not match closing balance from previous statement (\(older.closingBalance.toString(places: 2, exact: true)))")
                }
            } else {
                // First statement
                if !newer.lines.isEmpty {
                    if newer.openingBalance.rounded(places: 2) != bankAccount.openingBalance.rounded(places: 2) {
                        // Need to update open opening balance
                        addMessage("Opening balance has been updated from \(bankAccount.openingBalance.toString(places: 2, exact: true)) to \(newer.openingBalance.toString(places: 2, exact: true))")
                        bankAccount.openingBalance = newer.openingBalance
                        bankAccount.save()
                    }
                }
            }
        }
    }
    
    func checkWithNext(bankAccount: BankAccount, older: Statement?, newer: Statement?, addError: (String)->(), addMessage: (String)->()) {
        // Check closing balance
        if let older = older {
            if let newer = newer {
                // Should match next statement
                if newer.openingBalance.rounded(places: 2) != older.closingBalance.rounded(places: 2) {
                    addError("Closing balance (\(older.closingBalance.toString(places: 2, exact: true))) does not match opening balance from subsequent statement (\(newer.openingBalance.toString(places: 2, exact: true)))")
                }
            } else {
                // Last statement
                if !lines.isEmpty {
                    if older.closingBalance.rounded(places: 2) != bankAccount.currentBalance.rounded(places: 2) {
                        // Need to update open current balance
                        addMessage("Current balance has been updated from \(bankAccount.currentBalance.toString(places: 2, exact: true)) to \(older.closingBalance.toString(places: 2, exact: true))")
                        bankAccount.currentBalance = older.closingBalance
                        bankAccount.save()
                    }
                }
            }
        }
    }
}
