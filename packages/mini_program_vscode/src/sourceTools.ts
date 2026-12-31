import * as vscode from 'vscode';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { spawn, ChildProcessWithoutNullStreams } from 'node:child_process';
import { createInterface } from 'node:readline';
import { resolveCliInvocation } from './cli';
import { configuredCliPath } from './extensionSupport/workspace';
import { completionKind, currentReport, Report, sourceKey, Span } from './sourceProtocol';

function project(document?: vscode.TextDocument): string | undefined {
  if (!document || document.uri.scheme !== 'file' || !vscode.workspace.isTrusted) return;
  const workspace = vscode.workspace.getWorkspaceFolder(document.uri);
  if (!workspace) return;
  let root = path.dirname(document.fileName);
  while (true) {
    if (sourceKey(root, document.fileName) && fs.existsSync(path.join(root, 'manifest.json'))
        && fs.existsSync(path.join(root, 'mp'))) return root;
    if (root === workspace.uri.fsPath || root === path.dirname(root)) return;
    root = path.dirname(root);
  }
}

function range(document: vscode.TextDocument, span: Span) {
  return new vscode.Range(document.positionAt(span.offset), document.positionAt(span.offset + span.length));
}

// One local analyzer for the active mini-program. Never run a build on edit.
export function registerSourceTools(context: vscode.ExtensionContext, output: vscode.OutputChannel) {
  const diagnostics = vscode.languages.createDiagnosticCollection('MiniProgram');
  let root: string | undefined;
  let processHandle: ChildProcessWithoutNullStreams | undefined;
  let timer: NodeJS.Timeout | undefined;
  let revision = 0;
  let report: Report | undefined;
  let refresh = false;

  function stop() {
    clearTimeout(timer);
    revision++;
    report = undefined;
    diagnostics.clear();
    processHandle?.stdin.end();
    processHandle = undefined;
  }

  function start(cwd: string) {
    const cli = resolveCliInvocation(configuredCliPath(), ['analyze', '--stdio']);
    const child = spawn(cli.command, cli.args, {cwd, shell: cli.shell, windowsHide: true});
    processHandle = child;
    const failed = () => {
      if (child !== processHandle) return;
      stop();
      output.appendLine('Source diagnostics stopped. Check miniProgram.cliPath and miniprogram analyze --help.');
    };
    child.on('error', failed);
    child.stdin.on('error', failed);
    child.on('close', failed);
    child.stderr.resume();
    createInterface({input: child.stdout}).on('line', line => {
      if (child !== processHandle) return;
      const next = currentReport(line, revision);
      if (next === undefined) return;
      if (next === null) {
        diagnostics.clear();
        report = undefined;
        output.appendLine('Check manifest.json and mini-program sources.');
        return;
      }
      report = next;
      diagnostics.clear();
      for (const doc of vscode.workspace.textDocuments) {
        const key = sourceKey(cwd, doc.fileName);
        if (!key || doc.uri.scheme !== 'file') continue;
        diagnostics.set(doc.uri, next.issues.filter(i => i.file === key).map(issue => {
          const d = new vscode.Diagnostic(range(doc, issue), issue.message, issue.severity === 'error'
            ? vscode.DiagnosticSeverity.Error : vscode.DiagnosticSeverity.Warning);
          d.source = 'MiniProgram';
          d.code = issue.code;
          return d;
        }));
      }
    });
    return child;
  }

  function schedule(reload = false) {
    if (!root) return;
    refresh ||= reload;
    const id = ++revision;
    clearTimeout(timer);
    timer = setTimeout(() => {
      if (!root || !vscode.workspace.isTrusted || revision !== id) return;
      const edits: Record<string, string> = {};
      for (const doc of vscode.workspace.textDocuments) {
        if (doc.uri.scheme !== 'file') continue;
        const key = sourceKey(root, doc.fileName);
        if (key && doc.isDirty) edits[key] = doc.getText();
      }
      const child = processHandle ?? start(root);
      child.stdin.write(JSON.stringify({id, refresh, edits}) + '\n');
      refresh = false;
    }, 250);
  }

  function activate() {
    const next = project(vscode.window.activeTextEditor?.document);
    if (next !== root) {
      stop();
      root = next;
    }
    schedule(true);
  }
  const selector = {language: 'dart', scheme: 'file'};
  const changed = (doc: vscode.TextDocument, reload: boolean) => {
    if (root && sourceKey(root, doc.fileName)) {
      diagnostics.delete(doc.uri);
      schedule(reload);
    }
  };
  const watcher = vscode.workspace.createFileSystemWatcher('**/{mp,lib}/**/*.dart');
  const diskChanged = (uri: vscode.Uri) => {
    if (root && sourceKey(root, uri.fsPath)) schedule(true);
  };
  context.subscriptions.push(
    {dispose: stop}, diagnostics, watcher,
    watcher.onDidCreate(diskChanged), watcher.onDidChange(diskChanged), watcher.onDidDelete(diskChanged),
    vscode.workspace.onDidGrantWorkspaceTrust(activate),
    vscode.window.onDidChangeActiveTextEditor(activate),
    vscode.workspace.onDidChangeConfiguration(e => {
      if (e.affectsConfiguration('miniProgram.cliPath')) { stop(); activate(); }
    }),
    vscode.workspace.onDidChangeTextDocument(e => changed(e.document, false)),
    vscode.workspace.onDidSaveTextDocument(doc => changed(doc, true)),
    vscode.workspace.onDidCloseTextDocument(doc => changed(doc, true)),
    vscode.languages.registerCodeActionsProvider(selector, {
      provideCodeActions(doc, selection) {
        if (!root || !report || report.id !== revision) return [];
        const key = sourceKey(root, doc.fileName);
        const actions: vscode.CodeAction[] = [];
        for (const issue of report.issues) {
          if (issue.file !== key || !issue.replacement) continue;
          const affected = range(doc, issue);
          if (!affected.intersection(selection)) continue;
          const action = new vscode.CodeAction(issue.code === 'mp.https' ? 'Use HTTPS' :
            issue.code === 'mp.parameter' ? 'Rename to ' + issue.replacement : 'Use positive value', vscode.CodeActionKind.QuickFix);
          action.edit = new vscode.WorkspaceEdit();
          action.edit.replace(doc.uri, affected, issue.replacement);
          actions.push(action);
        }
        return actions;
      },
    }, {providedCodeActionKinds: [vscode.CodeActionKind.QuickFix]}),
    vscode.languages.registerCompletionItemProvider(selector, {
      provideCompletionItems(doc, pos) {
        if (!root || !sourceKey(root, doc.fileName)) return;
        const prefix = doc.lineAt(pos).text.slice(0, pos.character);
        const kind = completionKind(prefix);
        if (kind) {
          const typed = prefix.match(/[\w.-]*$/)![0];
          const length = kind === 'state' ? typed.slice('state.'.length).length : typed.length;
          return report?.symbols.filter(s => s.kind === kind).map(s => {
            const item = new vscode.CompletionItem(s.name, vscode.CompletionItemKind.Reference);
            item.detail = 'MiniProgram ' + kind + ' • ' + s.file;
            item.range = new vscode.Range(pos.translate(0, -length), pos);
            return item;
          });
        }
        if (!/\bmpw\w*$/i.test(prefix)) return;
        const item = new vscode.CompletionItem('mpwidget', vscode.CompletionItemKind.Snippet);
        item.insertText = new vscode.SnippetString('class $1 extends MpStatelessWidget {\n  const $1();\n\n  @override\n  MpWidget build(MpContext context) => MpText(\'$2\');\n}');
        item.detail = 'Reusable mini-program widget';
        return [item];
      },
    }, "'", '"', '.'),
    vscode.languages.registerHoverProvider(selector, {
      provideHover(doc, pos) {
        if (!root || !report || report.id !== revision) return;
        const key = sourceKey(root, doc.fileName);
        const offset = doc.offsetAt(pos);
        const ref = report.references.find(s => s.file === key && s.offset <= offset && offset < s.offset + s.length);
        if (!ref) return;
        const declaration = report.symbols.find(s => s.kind === ref.kind && s.name === ref.name);
        const message = new vscode.MarkdownString().appendText('MiniProgram ' + ref.kind + ' • ' + ref.name);
        if (declaration) message.appendText(' — ' + declaration.file);
        return new vscode.Hover(message, range(doc, ref));
      },
    }),
    vscode.languages.registerDefinitionProvider(selector, {
      async provideDefinition(doc, pos) {
        if (!root || !report || report.id !== revision) return;
        const key = sourceKey(root, doc.fileName);
        const offset = doc.offsetAt(pos);
        const ref = report.references.find(s => s.file === key && s.offset <= offset && offset < s.offset + s.length);
        const symbol = report.symbols.find(s => s.kind === ref?.kind && s.name === ref.name);
        if (!symbol) return;
        const file = path.join(root, symbol.file);
        if (!sourceKey(root, file)) return;
        const target = await vscode.workspace.openTextDocument(vscode.Uri.file(file));
        return new vscode.Location(target.uri, range(target, symbol));
      },
    }),
  );
  activate();
}
