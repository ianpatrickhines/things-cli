import ArgumentParser
import Foundation

@main
struct ThingsCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "things-cli",
        abstract: "A CLI for Things 3 with GTD sync support",
        version: "1.0.0",
        subcommands: [
            ListTodos.self,
            Show.self,
            Add.self,
            Complete.self,
            Uncomplete.self,
            Delete.self,
            Tags.self,
            SetTags.self,
            Projects.self,
            Areas.self,
            Search.self,
            SyncStatus.self,
        ],
        defaultSubcommand: ListTodos.self
    )
}

// MARK: - List Command

struct ListTodos: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List to-dos from a Things list"
    )

    @Argument(help: "List name: inbox, today, anytime, upcoming, someday, logbook, trash")
    var listName: String = "inbox"

    @Flag(name: .long, help: "Include completed to-dos")
    var includeCompleted = false

    func run() throws {
        let result = try ThingsAppleScript.getTodos(from: listName, includeCompleted: includeCompleted)
        print(result)
    }
}

// MARK: - Show Command

struct Show: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Show a specific to-do by ID"
    )

    @Argument(help: "The to-do ID")
    var id: String

    func run() throws {
        let result = try ThingsAppleScript.getTodo(id: id)
        print(result)
    }
}

// MARK: - Add Command

struct Add: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Add a new to-do"
    )

    @Argument(help: "The to-do title")
    var title: String

    @Option(name: .shortAndLong, help: "Notes for the to-do")
    var notes: String?

    @Option(name: .shortAndLong, parsing: .upToNextOption, help: "Tags to add")
    var tags: [String] = []

    @Option(name: .shortAndLong, help: "Project to add to")
    var project: String?

    @Option(name: .shortAndLong, help: "Area to add to")
    var area: String?

    @Option(name: .shortAndLong, help: "When: today, tomorrow, evening, anytime, someday, or YYYY-MM-DD")
    var when: String?

    @Option(name: .long, help: "Due date (YYYY-MM-DD)")
    var due: String?

    @Option(name: .long, help: "Deadline (YYYY-MM-DD)")
    var deadline: String?

    @Option(name: .long, help: "Heading within project")
    var heading: String?

    @Option(name: .long, help: "GTD ID for sync tracking (stored in notes)")
    var gtdId: String?

    @Option(name: .long, help: "GTD context for sync (stored in notes)")
    var context: String?

    func run() throws {
        // Build notes with optional GTD metadata
        var finalNotes = notes ?? ""

        if gtdId != nil || context != nil {
            if !finalNotes.isEmpty {
                finalNotes += "\n\n"
            }
            finalNotes += "---\n"
            if let gtdId = gtdId {
                finalNotes += "gtd-id: \(gtdId)\n"
            }
            if let context = context {
                finalNotes += "context: \(context)\n"
            }
        }

        let todoId = try ThingsURLScheme.addTodo(
            title: title,
            notes: finalNotes.isEmpty ? nil : finalNotes,
            tags: tags.isEmpty ? nil : tags,
            project: project,
            area: area,
            dueDate: due,
            deadline: deadline,
            when: when,
            heading: heading
        )

        // Output the created todo info
        struct AddResult: Codable {
            let success: Bool
            let title: String
            let id: String?
            let tags: [String]
        }

        let result = AddResult(
            success: true,
            title: title,
            id: todoId,
            tags: tags
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(result)
        if let json = String(data: data, encoding: .utf8) {
            print(json)
        }
    }
}

// MARK: - Complete Command

struct Complete: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Mark a to-do as complete"
    )

    @Argument(help: "The to-do ID")
    var id: String

    func run() throws {
        try ThingsAppleScript.completeTodo(id: id)
        print("{\"completed\": true, \"id\": \"\(id)\"}")
    }
}

// MARK: - Uncomplete Command

struct Uncomplete: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Reopen a completed to-do"
    )

    @Argument(help: "The to-do ID")
    var id: String

    func run() throws {
        try ThingsAppleScript.uncompleteTodo(id: id)
        print("{\"reopened\": true, \"id\": \"\(id)\"}")
    }
}

// MARK: - Delete Command

struct Delete: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Delete a to-do"
    )

    @Argument(help: "The to-do ID")
    var id: String

    func run() throws {
        try ThingsAppleScript.deleteTodo(id: id)
        print("{\"deleted\": true, \"id\": \"\(id)\"}")
    }
}

// MARK: - Tags Command

struct Tags: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "List all tags"
    )

    func run() throws {
        let result = try ThingsAppleScript.getTags()
        print(result)
    }
}

// MARK: - SetTags Command

struct SetTags: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "set-tags",
        abstract: "Set tags on a to-do"
    )

    @Argument(help: "The to-do ID")
    var id: String

    @Option(name: .shortAndLong, parsing: .upToNextOption, help: "Tags to set")
    var tags: [String] = []

    func run() throws {
        try ThingsAppleScript.setTodoTags(id: id, tagNames: tags)

        struct TagUpdate: Codable {
            let id: String
            let tags: [String]
        }

        let result = TagUpdate(id: id, tags: tags)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(result)
        if let json = String(data: data, encoding: .utf8) {
            print(json)
        }
    }
}

// MARK: - Projects Command

struct Projects: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "List all projects"
    )

    func run() throws {
        let result = try ThingsAppleScript.getProjects()
        print(result)
    }
}

// MARK: - Areas Command

struct Areas: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "List all areas"
    )

    func run() throws {
        let result = try ThingsAppleScript.getAreas()
        print(result)
    }
}

// MARK: - Search Command

struct Search: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Search in Things (opens Things app)"
    )

    @Argument(help: "Search query")
    var query: String

    func run() throws {
        try ThingsURLScheme.search(query: query)
        print("{\"searching\": \"\(query)\"}")
    }
}

// MARK: - SyncStatus Command

struct SyncStatus: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "sync-status",
        abstract: "Get sync status for GTD reconciliation"
    )

    @Option(name: .long, help: "List to sync: inbox, today, anytime, someday")
    var list: String = "inbox"

    @Flag(name: .long, help: "Include completed items")
    var includeCompleted = false

    func run() throws {
        let result = try ThingsAppleScript.getTodos(from: list, includeCompleted: includeCompleted)
        print(result)
    }
}
