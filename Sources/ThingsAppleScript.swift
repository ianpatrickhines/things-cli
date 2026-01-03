import Foundation

enum ThingsError: Error, LocalizedError {
    case scriptFailed(String)
    case notFound(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .scriptFailed(let message):
            return "AppleScript failed: \(message)"
        case .notFound(let item):
            return "\(item) not found"
        case .invalidResponse:
            return "Invalid response from Things"
        }
    }
}

struct ThingsAppleScript {

    /// Execute AppleScript and return result
    @discardableResult
    static func execute(_ script: String) throws -> String? {
        let tempFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("things-cli-\(UUID().uuidString).scpt")
        try script.write(to: tempFile, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = [tempFile.path]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        if process.terminationStatus != 0 {
            let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            throw ThingsError.scriptFailed(errorMessage)
        }

        let output = String(data: outputData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return output?.isEmpty == true ? nil : output
    }

    private static func escape(_ str: String) -> String {
        return str
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    // MARK: - List Operations

    /// Get all to-dos from a specific list
    static func getTodos(from list: String, includeCompleted: Bool = false) throws -> String {
        let statusFilter = includeCompleted ? "" : "whose status is open"
        let script = """
tell application "Things3"
    set q to ASCII character 34
    set output to "["
    set todoList to to dos of list "\(escape(list))" \(statusFilter)
    set isFirst to true
    repeat with t in todoList
        if not isFirst then
            set output to output & ","
        end if
        set isFirst to false

        set todoId to id of t
        set todoName to name of t
        set todoNotes to notes of t
        set todoStatus to status of t
        set todoDueDate to due date of t
        set todoTags to ""
        repeat with tg in tags of t
            if todoTags is not "" then
                set todoTags to todoTags & ","
            end if
            set todoTags to todoTags & name of tg
        end repeat

        set todoProject to ""
        try
            set todoProject to name of project of t
        end try

        set todoArea to ""
        try
            set todoArea to name of area of t
        end try

        set statusText to "open"
        if todoStatus is completed then set statusText to "completed"
        if todoStatus is canceled then set statusText to "canceled"

        set dueDateText to "null"
        if todoDueDate is not missing value then
            set dueDateText to q & (year of todoDueDate) & "-" & (my padNum(month of todoDueDate as integer)) & "-" & (my padNum(day of todoDueDate)) & q
        end if

        set escapedName to my escapeJSON(todoName)
        set escapedNotes to my escapeJSON(todoNotes)
        set escapedProject to my escapeJSON(todoProject)
        set escapedArea to my escapeJSON(todoArea)

        set output to output & "{" & q & "id" & q & ":" & q & todoId & q & "," & q & "title" & q & ":" & q & escapedName & q & "," & q & "notes" & q & ":" & q & escapedNotes & q & "," & q & "status" & q & ":" & q & statusText & q & "," & q & "dueDate" & q & ":" & dueDateText & "," & q & "tags" & q & ":[" & my formatTags(todoTags) & "]," & q & "project" & q & ":" & q & escapedProject & q & "," & q & "area" & q & ":" & q & escapedArea & q & "}"
    end repeat
    set output to output & "]"
    return output
end tell

on padNum(n)
    if n < 10 then
        return "0" & n
    end if
    return n as string
end padNum

on escapeJSON(str)
    set bs to ASCII character 92
    set q to ASCII character 34
    set output to ""
    repeat with c in characters of str
        if c is bs then
            set output to output & bs & bs
        else if c is q then
            set output to output & bs & q
        else if c is return then
            set output to output & bs & "n"
        else if c is (ASCII character 10) then
            set output to output & bs & "n"
        else if c is tab then
            set output to output & bs & "t"
        else
            set output to output & c
        end if
    end repeat
    return output
end escapeJSON

on formatTags(tagStr)
    set q to ASCII character 34
    if tagStr is "" then return ""
    set output to ""
    set oldDelims to AppleScript's text item delimiters
    set AppleScript's text item delimiters to ","
    set tagList to text items of tagStr
    set AppleScript's text item delimiters to oldDelims
    repeat with tg in tagList
        if output is not "" then
            set output to output & ","
        end if
        set output to output & q & tg & q
    end repeat
    return output
end formatTags
"""
        return try execute(script) ?? "[]"
    }

    /// Get all projects
    static func getProjects() throws -> String {
        let script = """
tell application "Things3"
    set q to ASCII character 34
    set output to "["
    set isFirst to true
    repeat with p in projects
        if not isFirst then
            set output to output & ","
        end if
        set isFirst to false

        set pId to id of p
        set pName to name of p
        set pArea to ""
        try
            set pArea to name of area of p
        end try
        set escapedName to my escapeJSON(pName)
        set escapedArea to my escapeJSON(pArea)
        set output to output & "{" & q & "id" & q & ":" & q & pId & q & "," & q & "name" & q & ":" & q & escapedName & q & "," & q & "area" & q & ":" & q & escapedArea & q & "}"
    end repeat
    set output to output & "]"
    return output
end tell

on escapeJSON(str)
    set bs to ASCII character 92
    set q to ASCII character 34
    set output to ""
    repeat with c in characters of str
        if c is bs then
            set output to output & bs & bs
        else if c is q then
            set output to output & bs & q
        else if c is return then
            set output to output & bs & "n"
        else
            set output to output & c
        end if
    end repeat
    return output
end escapeJSON
"""
        return try execute(script) ?? "[]"
    }

    /// Get all areas
    static func getAreas() throws -> String {
        let script = """
tell application "Things3"
    set q to ASCII character 34
    set output to "["
    set isFirst to true
    repeat with a in areas
        if not isFirst then
            set output to output & ","
        end if
        set isFirst to false

        set aId to id of a
        set aName to name of a
        set escapedName to my escapeJSON(aName)
        set output to output & "{" & q & "id" & q & ":" & q & aId & q & "," & q & "name" & q & ":" & q & escapedName & q & "}"
    end repeat
    set output to output & "]"
    return output
end tell

on escapeJSON(str)
    set bs to ASCII character 92
    set q to ASCII character 34
    set output to ""
    repeat with c in characters of str
        if c is bs then
            set output to output & bs & bs
        else if c is q then
            set output to output & bs & q
        else
            set output to output & c
        end if
    end repeat
    return output
end escapeJSON
"""
        return try execute(script) ?? "[]"
    }

    /// Get all tags
    static func getTags() throws -> String {
        let script = """
tell application "Things3"
    set q to ASCII character 34
    set output to "["
    set isFirst to true
    repeat with t in tags
        if not isFirst then
            set output to output & ","
        end if
        set isFirst to false

        set tId to id of t
        set tName to name of t
        set escapedName to my escapeJSON(tName)
        set output to output & "{" & q & "id" & q & ":" & q & tId & q & "," & q & "name" & q & ":" & q & escapedName & q & "}"
    end repeat
    set output to output & "]"
    return output
end tell

on escapeJSON(str)
    set bs to ASCII character 92
    set q to ASCII character 34
    set output to ""
    repeat with c in characters of str
        if c is bs then
            set output to output & bs & bs
        else if c is q then
            set output to output & bs & q
        else if c is return then
            set output to output & bs & "n"
        else if c is (ASCII character 10) then
            set output to output & bs & "n"
        else
            set output to output & c
        end if
    end repeat
    return output
end escapeJSON
"""
        return try execute(script) ?? "[]"
    }

    /// Get a specific to-do by ID
    static func getTodo(id: String) throws -> String {
        let script = """
tell application "Things3"
    set q to ASCII character 34
    set t to to do id "\(escape(id))"

    set todoId to id of t
    set todoName to name of t
    set todoNotes to notes of t
    set todoStatus to status of t
    set todoDueDate to due date of t
    set todoTags to ""
    repeat with tg in tags of t
        if todoTags is not "" then
            set todoTags to todoTags & ","
        end if
        set todoTags to todoTags & name of tg
    end repeat

    set todoProject to ""
    try
        set todoProject to name of project of t
    end try

    set todoArea to ""
    try
        set todoArea to name of area of t
    end try

    set statusText to "open"
    if todoStatus is completed then set statusText to "completed"
    if todoStatus is canceled then set statusText to "canceled"

    set dueDateText to "null"
    if todoDueDate is not missing value then
        set dueDateText to q & (year of todoDueDate) & "-" & (my padNum(month of todoDueDate as integer)) & "-" & (my padNum(day of todoDueDate)) & q
    end if

    set escapedName to my escapeJSON(todoName)
    set escapedNotes to my escapeJSON(todoNotes)
    set escapedProject to my escapeJSON(todoProject)
    set escapedArea to my escapeJSON(todoArea)

    return "{" & q & "id" & q & ":" & q & todoId & q & "," & q & "title" & q & ":" & q & escapedName & q & "," & q & "notes" & q & ":" & q & escapedNotes & q & "," & q & "status" & q & ":" & q & statusText & q & "," & q & "dueDate" & q & ":" & dueDateText & "," & q & "tags" & q & ":[" & my formatTags(todoTags) & "]," & q & "project" & q & ":" & q & escapedProject & q & "," & q & "area" & q & ":" & q & escapedArea & q & "}"
end tell

on padNum(n)
    if n < 10 then
        return "0" & n
    end if
    return n as string
end padNum

on escapeJSON(str)
    set bs to ASCII character 92
    set q to ASCII character 34
    set output to ""
    repeat with c in characters of str
        if c is bs then
            set output to output & bs & bs
        else if c is q then
            set output to output & bs & q
        else if c is return then
            set output to output & bs & "n"
        else if c is (ASCII character 10) then
            set output to output & bs & "n"
        else if c is tab then
            set output to output & bs & "t"
        else
            set output to output & c
        end if
    end repeat
    return output
end escapeJSON

on formatTags(tagStr)
    set q to ASCII character 34
    if tagStr is "" then return ""
    set output to ""
    set oldDelims to AppleScript's text item delimiters
    set AppleScript's text item delimiters to ","
    set tagList to text items of tagStr
    set AppleScript's text item delimiters to oldDelims
    repeat with tg in tagList
        if output is not "" then
            set output to output & ","
        end if
        set output to output & q & tg & q
    end repeat
    return output
end formatTags
"""
        return try execute(script) ?? "{}"
    }

    /// Complete a to-do
    static func completeTodo(id: String) throws {
        let script = """
tell application "Things3"
    set t to to do id "\(escape(id))"
    set status of t to completed
end tell
"""
        try execute(script)
    }

    /// Uncomplete (reopen) a to-do
    static func uncompleteTodo(id: String) throws {
        let script = """
tell application "Things3"
    set t to to do id "\(escape(id))"
    set status of t to open
end tell
"""
        try execute(script)
    }

    /// Delete a to-do
    static func deleteTodo(id: String) throws {
        let script = """
tell application "Things3"
    set t to to do id "\(escape(id))"
    delete t
end tell
"""
        try execute(script)
    }

    /// Move to-do to a project
    static func moveTodoToProject(id: String, projectName: String) throws {
        let script = """
tell application "Things3"
    set t to to do id "\(escape(id))"
    set p to project "\(escape(projectName))"
    move t to p
end tell
"""
        try execute(script)
    }

    /// Set tags on a to-do
    static func setTodoTags(id: String, tagNames: [String]) throws {
        let script = """
tell application "Things3"
    set t to to do id "\(escape(id))"
    set tag names of t to "\(tagNames.map { escape($0) }.joined(separator: ", "))"
end tell
"""
        try execute(script)
    }

    /// Get todos modified since a date (for sync)
    static func getTodosModifiedSince(list: String, sinceDate: Date) throws -> String {
        // Things doesn't have a direct "modified since" filter,
        // so we get all and filter client-side, or use modification date property
        return try getTodos(from: list, includeCompleted: true)
    }
}
