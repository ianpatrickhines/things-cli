import Foundation

/// Things 3 URL Scheme helper
/// Documentation: https://culturedcode.com/things/support/articles/2803573/
struct ThingsURLScheme {

    /// Add a new to-do via URL scheme
    static func addTodo(
        title: String,
        notes: String? = nil,
        tags: [String]? = nil,
        project: String? = nil,
        area: String? = nil,
        dueDate: String? = nil,  // Format: YYYY-MM-DD
        deadline: String? = nil,  // Format: YYYY-MM-DD
        when: String? = nil,  // "today", "tomorrow", "evening", "anytime", "someday", or YYYY-MM-DD
        list: String? = nil,  // "inbox", "today", "anytime", "someday"
        heading: String? = nil,
        completed: Bool? = nil,
        canceled: Bool? = nil
    ) throws -> String? {
        var components = URLComponents()
        components.scheme = "things"
        components.host = ""
        components.path = "/add"

        var queryItems: [URLQueryItem] = []

        queryItems.append(URLQueryItem(name: "title", value: title))

        if let notes = notes {
            queryItems.append(URLQueryItem(name: "notes", value: notes))
        }

        if let tags = tags, !tags.isEmpty {
            queryItems.append(URLQueryItem(name: "tags", value: tags.joined(separator: ",")))
        }

        if let project = project {
            queryItems.append(URLQueryItem(name: "list", value: project))
        } else if let area = area {
            queryItems.append(URLQueryItem(name: "list", value: area))
        } else if let list = list {
            queryItems.append(URLQueryItem(name: "list", value: list))
        }

        if let when = when {
            queryItems.append(URLQueryItem(name: "when", value: when))
        }

        if let dueDate = dueDate {
            queryItems.append(URLQueryItem(name: "due", value: dueDate))
        }

        if let deadline = deadline {
            queryItems.append(URLQueryItem(name: "deadline", value: deadline))
        }

        if let heading = heading {
            queryItems.append(URLQueryItem(name: "heading", value: heading))
        }

        if completed == true {
            queryItems.append(URLQueryItem(name: "completed", value: "true"))
        }

        if canceled == true {
            queryItems.append(URLQueryItem(name: "canceled", value: "true"))
        }

        // Request the ID to be returned via x-callback
        queryItems.append(URLQueryItem(name: "reveal", value: "false"))

        components.queryItems = queryItems

        guard let url = components.url else {
            throw ThingsError.scriptFailed("Failed to construct URL")
        }

        // Open the URL
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = [url.absoluteString]

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            throw ThingsError.scriptFailed("Failed to open Things URL")
        }

        // Give Things a moment to process
        Thread.sleep(forTimeInterval: 0.5)

        // Get the most recently created todo to return its ID
        // This is a workaround since URL scheme doesn't return the ID directly
        let recentTodo = try ThingsAppleScript.execute("""
tell application "Things3"
    set recentTodos to to dos of list "Inbox" whose name is "\(title.replacingOccurrences(of: "\"", with: "\\\""))"
    if (count of recentTodos) > 0 then
        return id of item 1 of recentTodos
    end if
    return ""
end tell
""")

        return recentTodo
    }

    /// Add a project via URL scheme
    static func addProject(
        title: String,
        notes: String? = nil,
        tags: [String]? = nil,
        area: String? = nil,
        when: String? = nil,
        deadline: String? = nil
    ) throws {
        var components = URLComponents()
        components.scheme = "things"
        components.host = ""
        components.path = "/add-project"

        var queryItems: [URLQueryItem] = []

        queryItems.append(URLQueryItem(name: "title", value: title))

        if let notes = notes {
            queryItems.append(URLQueryItem(name: "notes", value: notes))
        }

        if let tags = tags, !tags.isEmpty {
            queryItems.append(URLQueryItem(name: "tags", value: tags.joined(separator: ",")))
        }

        if let area = area {
            queryItems.append(URLQueryItem(name: "area", value: area))
        }

        if let when = when {
            queryItems.append(URLQueryItem(name: "when", value: when))
        }

        if let deadline = deadline {
            queryItems.append(URLQueryItem(name: "deadline", value: deadline))
        }

        components.queryItems = queryItems

        guard let url = components.url else {
            throw ThingsError.scriptFailed("Failed to construct URL")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = [url.absoluteString]

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            throw ThingsError.scriptFailed("Failed to open Things URL")
        }
    }

    /// Show a specific list in Things
    static func show(list: String) throws {
        var components = URLComponents()
        components.scheme = "things"
        components.host = ""
        components.path = "/show"

        components.queryItems = [
            URLQueryItem(name: "id", value: list)
        ]

        guard let url = components.url else {
            throw ThingsError.scriptFailed("Failed to construct URL")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = [url.absoluteString]

        try process.run()
        process.waitUntilExit()
    }

    /// Search in Things
    static func search(query: String) throws {
        var components = URLComponents()
        components.scheme = "things"
        components.host = ""
        components.path = "/search"

        components.queryItems = [
            URLQueryItem(name: "query", value: query)
        ]

        guard let url = components.url else {
            throw ThingsError.scriptFailed("Failed to construct URL")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = [url.absoluteString]

        try process.run()
        process.waitUntilExit()
    }
}
