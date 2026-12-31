import test from 'node:test';
import assert from 'node:assert/strict';
import { completionKind, currentReport, sourceKey } from '../src/sourceProtocol';

test('only current editor revision can publish diagnostics', () => {
  const reply = {id: 4, issues: [], symbols: [], references: []};
  assert.equal(currentReport(JSON.stringify(reply), 4)?.id, 4);
  assert.equal(currentReport(JSON.stringify(reply), 5), undefined);
  assert.equal(currentReport(JSON.stringify({id: 4, error: 'Invalid manifest'}), 4), null);
  assert.equal(currentReport('CLI starting...', 4), undefined);
});
test('route and state completions use the expected symbol kind', () => {
  assert.equal(completionKind("MpRouter.pushNamed('ord"), 'route');
  assert.equal(completionKind("MpRouter.popToScreen('p"), 'screen');
  assert.equal(completionKind("MpRouter.push('p"), 'screen');
  assert.equal(completionKind("MpText('{{state.cart."), 'state');
  assert.equal(completionKind("MpText('ord"), undefined);
  assert.equal(sourceKey('/root','/root/mp/ui.dart'),'mp/ui.dart');
  assert.equal(sourceKey('/root','/root/mp/.build/generated.dart'),undefined);
  assert.equal(sourceKey('/root','/other/mp/ui.dart'),undefined);
});
