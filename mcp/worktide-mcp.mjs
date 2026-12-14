#!/usr/bin/env node
// MCP server that lets Claude manage Worktide on this Mac. No dependencies.
// Each tool call is written as a file into the running app's inbox (see Sources/Mac/ClaudeInbox.swift)
// and the app's answer is read back. WORKTIDE_FOLDER=Worktide-Debug talks to a Debug build.
import { randomUUID } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";

const folder = path.join(
  os.homedir(), "Library/Containers/com.nacebertoncelj.worktide/Data/Library/Application Support",
  process.env.WORKTIDE_FOLDER || "Worktide", "claude");

const day = { type: "string", description: "Day as YYYY-MM-DD. Today when left out." };
const task = { type: "string", description: "The task's id, from get_plan." };
const project = { type: "string", description: "A project's name or id. An empty string means no project (the “Others” group)." };
const start = { type: "string", description: "Start time as HH:MM, on the half hour. An empty string takes the task off the schedule." };
const minutes = { type: "integer", description: "Length in minutes, in half hours." };
const tool = (name, description, properties = {}, required = []) =>
  ({ name, description, inputSchema: { type: "object", properties, required } });

const tools = [
  tool("get_plan", "Read one day of the Worktide plan: all projects, that day's tasks (id, title, project, done, start, minutes) and whether focus is on. Call it first to get task ids.", { day }),
  tool("add_task", "Add a task to a day, optionally in a project and at a time.", { title: { type: "string" }, project, day, start, minutes }, ["title"]),
  tool("update_task", "Change a task: rename it, mark it done or not done, move it to another project or day (moving to another day drops its time), or set its time and length. Give only what changes.", { task, title: { type: "string" }, done: { type: "boolean" }, project, day, start, minutes }, ["task"]),
  tool("delete_task", "Delete a task.", { task }, ["task"]),
  tool("add_project", "Add a project (a group of tasks).", { name: { type: "string" } }, ["name"]),
  tool("rename_project", "Rename a project.", { project, name: { type: "string" } }, ["project", "name"]),
  tool("delete_project", "Delete a project together with ALL its tasks on every day. Ask the user first.", { project }, ["project"]),
  tool("start_focus", "Start focus on the Mac and the iPhone; the iPhone locks the chosen apps. Focus can only be ended by the user in the app. While focus is on, tasks can only be added or marked done."),
];

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function ask(request) {
  if (!fs.existsSync(folder)) {
    throw new Error("Worktide with Claude support has not run on this Mac yet. Open Worktide and try again.");
  }
  const name = randomUUID() + ".json";
  const requestFile = path.join(folder, "requests", name);
  const replyFile = path.join(folder, "replies", name);
  // Written beside the inbox and moved in, so the app never reads half a file.
  fs.writeFileSync(path.join(folder, name), JSON.stringify(request));
  fs.renameSync(path.join(folder, name), requestFile);
  for (let waited = 0; waited < 10000; waited += 50) {
    if (fs.existsSync(replyFile)) {
      const reply = JSON.parse(fs.readFileSync(replyFile, "utf8"));
      fs.rmSync(replyFile);
      if (reply.error) throw new Error(reply.error);
      return reply;
    }
    await sleep(50);
  }
  fs.rmSync(requestFile, { force: true });
  throw new Error("Worktide did not answer. Open Worktide on the Mac and try again.");
}

async function handle(message) {
  switch (message.method) {
    case "initialize":
      return {
        protocolVersion: message.params?.protocolVersion ?? "2025-06-18",
        capabilities: { tools: {} },
        serverInfo: { name: "worktide", version: "1.0.0" },
        instructions: "Worktide is the user's day planner (tasks grouped in projects, a schedule, focus). The Worktide app must be open on the Mac. Changes sync to the iPhone and can be undone in the app with ⌘Z.",
      };
    case "ping":
      return {};
    case "tools/list":
      return { tools };
    case "tools/call": {
      const { name, arguments: args = {} } = message.params;
      if (!tools.some((tool) => tool.name === name)) throw new Error(`Unknown tool ${name}`);
      try {
        const reply = await ask({ ...args, action: name === "get_plan" ? "plan" : name });
        return { content: [{ type: "text", text: JSON.stringify(reply, null, 1) }] };
      } catch (error) {
        return { content: [{ type: "text", text: error.message }], isError: true };
      }
    }
    default:
      throw Object.assign(new Error(`Unknown method ${message.method}`), { code: -32601 });
  }
}

readline.createInterface({ input: process.stdin }).on("line", async (line) => {
  if (!line.trim()) return;
  const message = JSON.parse(line);
  if (message.id === undefined) return; // a notification
  let answer;
  try {
    answer = { jsonrpc: "2.0", id: message.id, result: await handle(message) };
  } catch (error) {
    answer = { jsonrpc: "2.0", id: message.id, error: { code: error.code ?? -32603, message: error.message } };
  }
  process.stdout.write(JSON.stringify(answer) + "\n");
});
