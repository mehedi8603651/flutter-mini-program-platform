import path from 'node:path';

export interface Span {
  file: string;
  offset: number;
  length: number;
}
export interface SymbolInfo extends Span {
  name: string;
  kind: string;
}
export interface Issue extends Span {
  code: string;
  message: string;
  severity: 'warning' | 'error';
  replacement?: string;
}
export interface Report {
  id: number;
  issues: Issue[];
  symbols: SymbolInfo[];
  references: SymbolInfo[];
}

export function currentReport(line: string, revision: number): Report | null | undefined {
  try {
    const result = JSON.parse(line);
    if (result?.id === revision && result.error) return null;
    if (result?.id === revision && Array.isArray(result.issues)
        && Array.isArray(result.symbols) && Array.isArray(result.references)) return result;
  } catch { /* Ignore launcher notices before the protocol starts. */ }
  return undefined;
}

export function sourceKey(root: string, file: string): string | undefined {
  const key = path.relative(root, file).split(path.sep).join('/');
  if (key === 'manifest.json' || /^(mp|lib)\/(?!\.build\/).+\.dart$/.test(key)) return key;
  return undefined;
}

export function completionKind(prefix: string): string | undefined {
  if (/\{\{state\.[\w.]*$/.test(prefix)) return 'state';
  const match = /MpRouter\.(pushNamed|goNamed|replaceNamed|push|replace|reset|popToScreen)\(\s*['"][\w.-]*$/.exec(prefix);
  if (match) return match[1].endsWith('Named') ? 'route' : 'screen';
  return undefined;
}
