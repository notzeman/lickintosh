pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var tools: [
        {
            name: "run",
            description: "Runs a shell command on the user's system. The user must approve before it runs.",
            parameters: {
                type: "object",
                properties: {
                    command: { type: "string", description: "The shell command to run" }
                },
                required: ["command"]
            }
        },
        {
            name: "read",
            description: "Reads a file on the user's system. The user must approve before it is read.",
            parameters: {
                type: "object",
                properties: {
                    path: { type: "string", description: "Absolute path of the file to read" }
                },
                required: ["path"]
            }
        },
        {
            name: "write",
            description: "Writes a WHOLE file, overwriting it if it exists. The user must approve before it is written.",
            parameters: {
                type: "object",
                properties: {
                    path:    { type: "string", description: "Absolute path of the file to write" },
                    content: { type: "string", description: "Full content to write to the file" }
                },
                required: ["path", "content"]
            }
        },
        {
            name: "edit",
            description: "Edits part of an existing file by replacing an exact text with another. The text to replace must match the current file content EXACTLY (spaces, indentation), or the edit fails. The user must approve before the change.",
            parameters: {
                type: "object",
                properties: {
                    path:     { type: "string", description: "Absolute path of the file to edit" },
                    old_text: { type: "string", description: "Exact current text to replace" },
                    new_text: { type: "string", description: "Replacement text" }
                },
                required: ["path", "old_text", "new_text"]
            }
        }
    ]

    function forAnthropic() {
        return root.tools.map(function(t) {
            return { name: t.name, description: t.description, input_schema: t.parameters }
        })
    }

    function forOpenAI() {
        return root.tools.map(function(t) {
            return { type: "function", function: { name: t.name, description: t.description, parameters: t.parameters } }
        })
    }

    function forGemini() {
        return [{
            functionDeclarations: root.tools.map(function(t) {
                return { name: t.name, description: t.description, parameters: t.parameters }
            })
        }]
    }

    function toAction(name, args) {
        if (name === "run")   return { type: "run", cmd: args.command || "" }
        if (name === "read")  return { type: "read", cmd: args.path || "" }
        if (name === "write") return { type: "write", path: args.path || "", newContent: args.content || "" }
        if (name === "edit")  return { type: "edit", path: args.path || "", edits: [{ oldText: args.old_text || "", newText: args.new_text || "" }] }
        return null
    }
}
