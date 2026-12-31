import 'dart:convert';

import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('public BLE authoring emits explicit deterministic pure-Dart actions', () {
    final scan = MpBluetooth.scan(
      serviceUuids: ['180D'],
      targetState: 'ble.devices',
    );
    expect(scan.toJson(), {
      'type': 'bluetooth.scan',
      'props': {
        'serviceUuids': ['0000180d-0000-1000-8000-00805f9b34fb'],
        'timeoutMs': 5000,
        'maxDevices': 20,
        'targetState': 'ble.devices',
      },
    });
    final actions = [
      MpBluetooth.getState(),
      scan,
      MpBluetooth.stopScan(),
      MpBluetooth.connect(deviceId: '{{item.deviceId}}'),
      MpBluetooth.disconnect(),
      MpBluetooth.discoverServices(targetState: 'ble.services'),
      MpBluetooth.read(
        serviceUuid: '180d',
        characteristicUuid: '2a37',
        targetState: 'ble.value',
      ),
      MpBluetooth.write(
        serviceUuid: '180d',
        characteristicUuid: '2a37',
        valueHex: 'AABB',
      ),
      MpBluetooth.subscribe(
        serviceUuid: '180d',
        characteristicUuid: '2a37',
        targetState: 'ble.latest',
      ),
      MpBluetooth.unsubscribe(serviceUuid: '180d', characteristicUuid: '2a37'),
    ];
    expect(actions.map((a) => a.type).toSet().length, 10);
    expect(
      jsonEncode(scan.toJson()),
      '{"type":"bluetooth.scan","props":{"maxDevices":20,"serviceUuids":["0000180d-0000-1000-8000-00805f9b34fb"],"targetState":"ble.devices","timeoutMs":5000}}',
    );
    expect((actions[7].toJson()['props'] as Map)['valueHex'], 'aabb');
  });
  test('BLE authoring rejects unsafe values and overlapping output state', () {
    expect(
      () => MpBluetooth.connect(deviceId: 'AA:BB:CC:DD:EE:FF'),
      throwsA(anything),
    );
    expect(
      () => MpBluetooth.scan(targetState: 'ble', errorState: 'ble.error'),
      throwsArgumentError,
    );
    expect(
      () => MpBluetooth.scan(targetState: 'ble.devices', maxDevices: 100),
      throwsFormatException,
    );
    expect(
      () => MpBluetooth.write(
        serviceUuid: '180d',
        characteristicUuid: '2a37',
        valueHex: '00' * 21,
      ),
      throwsFormatException,
    );
  });
}
