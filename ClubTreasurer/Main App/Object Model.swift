//
//  Object Model.swift
//  SystemControl
//
//  Created by Marc Shearer on 19/09/2024.
//

import CoreData

public class Model {
    public var entities: [Entity]
    
    public var model: NSManagedObjectModel {
        let result = NSManagedObjectModel()
        result.entities = entities.map{$0.entity}
        return result
    }
    
    init(_ entities: Entity...) {
        self.entities = entities
    }
    
    init(_ entities: [Entity]) {
        self.entities = entities
    }
}

@Observable public class ViewModel: NSObject, ViewModelProtocol {
    
    public var entity: Entity? = nil
    public var id: UUID { fatalError("Must be overridden") }
    public var managedObject: NSManagedObject? = nil
    
    public var newManagedObject: NSManagedObject {
        fatalError("Must be overridden")
    }
    
    public class func loadData(createDefaultData: Bool) {
        // Should be overridden
    }
    
    public func beforeSave() {
    }
    
    public func beforeInsert() {
    }
    
    
    public func beforeRemove() {
    }
    
    @objc dynamic public class func createDefaultData() {
    }
    
    public var exists: Bool {
        fatalError("Must be overridden")
    }
    
    public var isNew: Bool {
        return self.managedObject == nil
    }
    
    @objc dynamic public func saveMessage(name: String) -> String {
        fatalError("Must be overridden")
    }
    
    @objc dynamic public func otherValue(forKey key: String) -> Any? {
        // Primarily to make derived values available in sorts
        fatalError("Unknown property '\(key)'")
    }
    
    let loadKeys: [(String,SortDirection)] = []
    
    var changed: Bool {
        get {
            var result = false
            if let entity = entity {
                entity.forEach { (name, type, isOptional, custom) in
                    if let managedObject = managedObject {
                        let moValue = managedObject.value(forKey: name)
                        let vmValue = self.value(forKey: name)
                        if isOptional {
                            if (vmValue == nil && moValue != nil) || (vmValue != nil && vmValue == nil) {
                                result = true
                            }
                        }
                        if result == false {
                            switch type {
                            case .int:
                                if let vmValue = vmValue as? Int, let moValue = moValue as? Int {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else if let vmValue = vmValue as? Int16, let moValue = moValue as? Int16 {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else if let vmValue = vmValue as? Int32, let moValue = moValue as? Int32 {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else if let vmValue = vmValue as? Int64, let moValue = moValue as? Int64 {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .string:
                                if let vmValue = vmValue as? String, let moValue = moValue as? String {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .boolean:
                                if let vmValue = vmValue as? Bool, let moValue = moValue as? Bool {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .date:
                                if let vmValue = vmValue as? Date, let moValue = moValue as? Date {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .float:
                                if let vmValue = vmValue as? Float, let moValue = moValue as? Float {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .uuid:
                                if let vmValue = vmValue as? UUID, let moValue = moValue as? UUID {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                }
                            case .data:
                                if let vmValue = vmValue as? Data, let moValue = moValue as? Data {
                                    if vmValue != moValue {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .viewModel:
                                if let vmValue = vmValue as? ViewModel, let moValue = moValue as? ViewModel {
                                    if !(vmValue.id == moValue.id) {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .int16Enum:
                                if let vmValue = (vmValue as? any Int16Enum), let moValue = (moValue as? any Int16Enum) {
                                    if !(vmValue.rawValue == moValue.rawValue) {
                                        result = true
                                    }
                                } else {
                                    result = true
                                }
                            case .notSupported:
                                fatalError("Attribute type not supported")
                            }
                        }
                    } else {
                        result = true
                    }
                }
            } else {
                result = true
            }
            return result
        }
    }
    
    func stringValue(for name: String) -> String? {
        var result: String? = nil
        if let entity = entity {
            if let attribute = entity.attributes.first(where: { ($0.equivalent ?? $0.name) == name }) {
                switch attribute.equivalentType {
                case .int:
                    if let value = value(forKey: name) as? Int {
                        result = value.toString()
                    }
                case .string:
                    if let value = value(forKey: name) as? String {
                        result = value
                    }
                case .boolean:
                    if let value = value(forKey: name) as? Bool {
                        result = (value ? "true" : "false")
                    }
                case .date:
                    if let value = value(forKey: name) as? Date {
                        result = value.toString()
                    }
                case .float:
                    if let value = value(forKey: name) as? Float {
                        result = value.toString(places: 2, exact: true)
                    }
                case .uuid:
                    if let value = value(forKey: name) as? UUID {
                        result = value.uuidString
                    }
                case .int16Enum:
                    if let value = value(forKey: name) as? any Int16Enum {
                        result = value.string
                    }
                default:
                    break
                }
            }
        }
        return result
    }
    
    func revert() {
        entity?.forEach { (name, type, isOptional, custom) in
            if let moValue = managedObject?.value(forKey: name) {
                self.setValue(moValue, forKey: name)
            } else {
                if isOptional {
                    self.setValue(nil, forKey: name)
                } else {
                    fatalError("Invalid value in view model")
                }
            }
        }
    }
    
    func copy(from: ViewModel, copyMO: Bool = true) {
        entity?.forEach { (name, type, isOptional, custom) in
            if let fromValue = from.value(forKey: name) {
                self.setValue(fromValue, forKey: name)
            } else {
                if isOptional {
                    self.setValue(nil, forKey: name)
                } else {
                    fatalError("Invalid value in view model")
                }
            }
        }
        if copyMO {
            self.managedObject = from.managedObject
        }
    }
    
    func updateMO() {
        entity?.forEach { (name, type, isOptional, custom) in
            if let managedObject = managedObject {
                if let vmValue = self.value(forKey: name) {
                    managedObject.setValue(vmValue, forKey: name)
                } else {
                    if isOptional {
                        managedObject.setValue(nil, forKey: name)
                    } else {
                        fatalError("Invalid value in view model")
                    }
                }
            }
        }
    }
    
    override public func value(forKey key: String) -> Any? {
        switch key {
        default : fatalError("Unknown property '\(key)'")
        }
    }
    
    override public func setValue(_ value: Any?, forKey key: String) {
        switch key {
        default : fatalError("Unknown property '\(key)'")
        }
    }
    
    override public var description: String {
        "ViewModel base instance"
    }
    
    override public var debugDescription: String {
        self.description
    }
    
    class func sort(_ first: ViewModel, _ second: ViewModel, sortKeys: [(value: String, direction: SortDirection)]) -> Bool {
        // Returns true if the first record is less than the second on the sort criteria
        var sign: [Int: Int] = [:]
        var result = false
        for (index, key) in sortKeys.enumerated() {
            if let firstValue = ViewModel.value(in: first, forKey: key.value) as? Float, let secondValue = ViewModel.value(in: second, forKey: key.value) as? Float {
                // Also handles Ints and Bools
                sign[index] = (firstValue == secondValue ? 0 : firstValue < secondValue ? -1 : 1) * (key.direction == .descending ? -1 : 1)
            } else if let firstValue = ViewModel.value(in: first, forKey: key.value) as? String, let secondValue = ViewModel.value(in: second, forKey: key.value) as? String {
                sign[index] = (firstValue == secondValue ? 0 : firstValue < secondValue ? -1 : 1) * (key.direction == .descending ? -1 : 1)
            } else if let firstValue = ViewModel.value(in: first, forKey: key.value) as? Int, let secondValue = ViewModel.value(in: second, forKey: key.value) as? Int {
                sign[index] = (firstValue == secondValue ? 0 : firstValue < secondValue ? -1 : 1) * (key.direction == .descending ? -1 : 1)
            } else if let firstValue = ViewModel.value(in: first, forKey: key.value) as? Date, let secondValue = ViewModel.value(in: second, forKey: key.value) as? Date {
                sign[index] = (firstValue == secondValue ? 0 : firstValue < secondValue ? -1 : 1) * (key.direction == .descending ? -1 : 1)
            } else {
                fatalError("This type is not supported")
            }
        }
        for index in 0..<sortKeys.count {
            if sign[index] == 0 {
                // Equal - look at next level
            } else if sign[index] ?? 0 > 0 {
                // First > Second - return false
                result = false
                break
            } else {
                // First < Second - return true
                result = true
                break
            }
        }
        return result
    }
    
    private class func value(in viewModel: ViewModel, forKey key: String) -> Any? {
        var result: Any?
        if key.contains(".") {
            let subKeys = key.split(at: ".")
            var viewModel = viewModel
            for (index, subKey) in subKeys.enumerated() {
                if index == subKeys.indices.last {
                    result = viewModel.value(forKey: subKey)
                } else if let subViewModel = viewModel.value(forKey: subKey) as? ViewModel {
                    viewModel = subViewModel
                } else {
                    break
                }
            }
        } else {
            result =  viewModel.value(forKey: key)
        }
        return result
    }
}

public protocol ViewModelProtocol: Identifiable, CustomStringConvertible, CustomDebugStringConvertible {
    var id: UUID {get}
    var newManagedObject: NSManagedObject {get}
    func value(forKey key: String) -> Any?
    func setValue(_: Any?, forKey: String)
    static func loadData(createDefaultData: Bool)
    static func createDefaultData()
}

public protocol DataStoreProtocol: AnyObject {
    associatedtype DataModel: ViewModel
    static var masterData: [DataModel] { get set }
}

extension DataStoreProtocol where Self: ViewModel {
    
    public func insert(viewModel: DataModel, action: (ViewModel)->()) {
        assert(viewModel.isNew, "Cannot insert \(viewModel.entity?.name ?? "Entity") which already has a managed object")
        assert(!viewModel.exists, "\(viewModel.entity?.name ?? "Entity") already exists and cannot be created")
        viewModel.beforeInsert()
        let newMO = viewModel.newManagedObject
        CoreData.update {
            viewModel.managedObject = newMO
            viewModel.updateMO()
            
            action(viewModel)
        }
    }
    
    public func remove(viewModel: DataModel, action: (ViewModel)->()) {
        assert(!viewModel.isNew, "Cannot remove \(viewModel.entity?.name ?? "Entity") which doesn't already have a managed object")
        assert(viewModel.exists, "\(viewModel.entity?.name ?? "Entity") does not exist and cannot be deleted")
        viewModel.beforeRemove()
        CoreData.update {
            action(viewModel)
            CoreData.context.delete(viewModel.managedObject!)
        }
    }
    
    public func save(viewModel: DataModel, action: (ViewModel)->()) {
        assert(!viewModel.isNew, "Cannot save \(viewModel.entity?.name ?? "Entity") which doesn't already have a managed object")
        assert(viewModel.exists, "\(viewModel.entity?.name ?? "Entity") does not exist and cannot be updated")
        viewModel.beforeSave()
        if viewModel.changed {
            CoreData.update {
                viewModel.updateMO()
            }
            action(viewModel)
        }
    }
}

public class Entity {
    public var name: String = ""
    public var className: String = ""
    public var attributes: [Attribute] = []
    public var viewModelType: any ViewModelProtocol.Type
    public var loadSequence: Int
    public var entity: NSEntityDescription {
        get {
            let result = NSEntityDescription()
            result.name = name
            result.managedObjectClassName = className
            result.properties = attributes.map{$0.property}
            return result
        }
    }
        
    init<T>(_ name: String, _ managedObject: T.Type, _ viewModelType: any ViewModelProtocol.Type, _ loadSequence: Int, _ attributes: Attribute...) where T: ManagedObject {
        self.viewModelType = viewModelType
        self.name = name
        self.className = NSStringFromClass(managedObject)
        self.loadSequence = loadSequence
        self.attributes = attributes
    }
    
    
    func forEach(action: (String, EntityAttributeType, Bool, Bool)->()) {
        for attribute in attributes {
            action(attribute.equivalent ?? attribute.name, attribute.equivalentType, attribute.isOptional, attribute.custom)
        }
    }
    
}

public class Attribute {
    var name: String = ""
    var attributeType: NSAttributeType = .stringAttributeType
    var isOptional: Bool = false
    var defaultValue: Any? = nil
    var custom: Bool = false
    var equivalent: String? = nil
    var equivalentType: EntityAttributeType = .notSupported
    
    public var property: NSAttributeDescription {
        get {
            let result = NSAttributeDescription()
            result.name = name
            result.attributeType = attributeType
            result.isOptional = isOptional
            result.defaultValue = defaultValue
            return result
        }
    }
    
    convenience init(_ name: String, _ type: NSAttributeType, isOptional: Bool = false, defaultValue: Any? = nil, equivalent: String? = nil, equivalentType: EntityAttributeType? = nil, custom: Bool = false) {
        self.init()
        self.name = name
        self.attributeType = type
        self.isOptional = isOptional
        self.defaultValue = defaultValue
        self.equivalent = equivalent
        self.equivalentType = equivalentType ?? EntityAttributeType(type: type)
        self.custom = custom
    }
}
    
public enum EntityAttributeType {
    case int
    case string
    case boolean
    case date
    case float
    case uuid
    case data
    case viewModel
    case int16Enum
    case notSupported
    
    init(type: NSAttributeType) {
        switch type {
        case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType:
            self = .int
        case .stringAttributeType:
            self = .string
        case .booleanAttributeType:
            self = .boolean
        case .dateAttributeType:
            self = .date
        case .floatAttributeType:
            self = .float
        case .UUIDAttributeType:
            self = .uuid
        case .binaryDataAttributeType:
            self = .data
        default:
            self = .notSupported
        }
    }
}

@propertyWrapper public struct IntProperty<RowType: NSManagedObject, IntType: BinaryInteger> {
    public let key: ReferenceWritableKeyPath<RowType, IntType>
    @available(*, unavailable) public var wrappedValue: Int {
        get { fatalError("This wrapper only works on instance properties of classes") }
        set { fatalError("This wrapper only works on instance properties of classes") }
    }
    
    init(_ key: ReferenceWritableKeyPath<RowType, IntType>) {
        self.key = key
    }
    
    public static subscript(
        _enclosingInstance instance: RowType,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<RowType, Int>,
        storage storageKeyPath: ReferenceWritableKeyPath<RowType, Self>
    ) -> Int {
        get {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            return Int(instance[keyPath: propertyWrapper.key])
        }
        set {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            instance[keyPath: propertyWrapper.key] = IntType(newValue)
        }
    }
}

@propertyWrapper public struct EnumProperty<RowType: NSManagedObject, IntType: BinaryInteger, EnumType: RawRepresentable> where EnumType.RawValue == IntType {
    
    public let key: ReferenceWritableKeyPath<RowType, IntType>
    
    @available(*, unavailable) public var wrappedValue: EnumType {
        get { fatalError("This wrapper only works on instance properties of classes") }
        set { fatalError("This wrapper only works on instance properties of classes") }
    }
    
    init(_ key: ReferenceWritableKeyPath<RowType, IntType>) {
        self.key = key
    }
    
    public static subscript(
        _enclosingInstance instance: RowType,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<RowType, EnumType>,
        storage storageKeyPath: ReferenceWritableKeyPath<RowType, Self>
    ) -> EnumType {
        get {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            return EnumType(rawValue: instance[keyPath: propertyWrapper.key])!
        }
        set {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            instance[keyPath: propertyWrapper.key] = newValue.rawValue
        }
    }
}

@propertyWrapper public struct LookupProperty<RowType: ManagedObject, ResultType: ViewModel> {
    
    public let key: ReferenceWritableKeyPath<RowType, UUID?>
    public let getLookup: (UUID?)->(ResultType?)
    
    @available(*, unavailable) public var wrappedValue: ResultType? {
        get { fatalError("This wrapper only works on instance properties of classes") }
        set { fatalError("This wrapper only works on instance properties of classes") }
    }
    
    init(_ key: ReferenceWritableKeyPath<RowType, UUID?>, _ getLookup: @escaping (UUID?)->(ResultType?)) {
        self.key = key
        self.getLookup = getLookup
    }
    
    public static subscript(
        _enclosingInstance instance: RowType,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<RowType, ResultType?>,
        storage storageKeyPath: ReferenceWritableKeyPath<RowType, Self>
    ) -> ResultType? {
        get {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            return propertyWrapper.getLookup(instance[keyPath: propertyWrapper.key])
        }
        set {
            let propertyWrapper = instance[keyPath: storageKeyPath]
            instance[keyPath: propertyWrapper.key] = newValue?.id
        }
    }
}

public class WrappedArray {
    public var array: [ViewModel] = []
}

public protocol Int16Enum : RawRepresentable where RawValue == Int16 {
    var string: String {get}
}
