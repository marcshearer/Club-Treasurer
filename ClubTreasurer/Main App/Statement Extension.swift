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
        let allocated = statementLines.map{allocated(line: $0)}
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
        MasterData.shared.statementLines.filter({ $0.statement == self})
    }
    
    func cascadeDelete() {
        for line in statementLines {
            line.cascadeDelete()
        }
        self.remove()
    }
}
