//
//  Statement Line Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 01/12/2026.
//

import Foundation

extension StatementLine {
    
    var allocations: [LineAllocation] {
        MasterData.shared.lineAllocations.filter({ $0.statementLine == self})
    }
    
    func cascadeDelete() {
        for allocation in allocations {
            allocation.cascadeDelete()
        }
        self.remove()
    }
}

@Observable @dynamicMemberLookup class StatementLineExtension: Identifiable {
    var line: StatementLine
    var allocated: Bool = false
    var onChange: (()->())? = nil
    
    var id: UUID { line.id }

    // Pass the existing BaseClass instance straight in
    init(_ line: StatementLine, onChange: (()->())? = nil) {
        self.line = line
        self.onChange = onChange
        self.updateAllocated()
    }
    
    func updateAllocated() {
        let allocatedAmount = line.allocations.reduce(0) {($0 + ($1.amount * $1.drCr.mult)) }
        self.allocated = (self.amount * self.drCr.mult) == allocatedAmount
        onChange?()
    }
    
    internal static func == (lhs: StatementLineExtension, rhs: StatementLineExtension) -> Bool {
        return lhs.id == rhs.id
    }
    
    internal static func == (lhs: StatementLineExtension, rhs: StatementLine) -> Bool {
        return lhs.id == rhs.id
    }
    
    internal static func == (lhs: StatementLine, rhs: StatementLineExtension) -> Bool {
        return lhs.id == rhs.id
    }
    
    // Forwards read/write properties directly
    subscript<T>(dynamicMember keyPath: WritableKeyPath<StatementLine, T>) -> T {
        get { line[keyPath: keyPath] }
        set { line[keyPath: keyPath] = newValue }
    }
    
    // Forwards read-only (let) properties directly
    subscript<T>(dynamicMember keyPath: KeyPath<StatementLine, T>) -> T {
        line[keyPath: keyPath]
    }
}


/*class StatementLineExtension : StatementLine {
    var allocated: Bool = false
    var onChange: (()->())? = nil
    
    init(_ line: StatementLine, onChange: (()->())? = nil) {
        super.init()
        self.onChange = onChange
        self.managedObject = line.managedObject
        self.revert()
        updateAllocated()
    }
    
    func updateAllocated() {
        let allocatedAmount = allocations.reduce(0) {($0 + ($1.amount * $1.drCr.mult)) }
        self.allocated = (self.amount * self.drCr.mult) == allocatedAmount
        onChange?()
    }
    
    internal static func == (lhs: StatementLineExtension, rhs: StatementLineExtension) -> Bool {
        return lhs.id == rhs.id
    }
    
    internal static func == (lhs: StatementLineExtension, rhs: StatementLine) -> Bool {
        return lhs.id == rhs.id
    }
    
    internal static func == (lhs: StatementLine, rhs: StatementLineExtension) -> Bool {
        return lhs.id == rhs.id
    }
}
*/
