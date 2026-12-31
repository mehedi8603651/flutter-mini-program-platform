import 'dart:convert';

import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  final action = MpState.increment('booking.count');

  test('icon variants serialize explicitly and deterministically', () {
    final builders = <String, MpNode Function()>{
      'standard': () => MpFloatingActionButton(
        icon: 'add',
        semanticLabel: 'Add booking',
        onPressed: action,
      ),
      'small': () => MpFloatingActionButton.small(
        icon: 'add',
        semanticLabel: 'Add booking',
        onPressed: action,
      ),
      'large': () => MpFloatingActionButton.large(
        icon: 'add',
        semanticLabel: 'Add booking',
        onPressed: action,
      ),
    };
    for (final entry in builders.entries) {
      final expected = <String, Object?>{
        'type': 'floatingActionButton',
        'props': <String, Object?>{
          'variant': entry.key,
          'icon': 'add',
          'semanticLabel': 'Add booking',
          'action': action.toJson(),
          'enabled': true,
        },
        'children': <Object?>[],
      };
      expect(entry.value().toJson(), expected);
      expect(
        jsonEncode(entry.value().toJson()),
        jsonEncode(entry.value().toJson()),
      );
    }
  });

  test(
    'extended text-only and icon variants preserve bindings and semantics',
    () {
      final textOnly = MpFloatingActionButton.extended(
        label: ' Book {{state.booking.count}} ',
        onPressed: action,
      ).toJson();
      expect(textOnly['props'], {
        'variant': 'extended',
        'label': 'Book {{state.booking.count}}',
        'semanticLabel': 'Book {{state.booking.count}}',
        'action': action.toJson(),
        'enabled': true,
      });
      final withIcon = MpFloatingActionButton.extended(
        label: 'Book',
        icon: 'add',
        semanticLabel: 'Create a booking',
        onPressed: action,
      ).toJson();
      expect((withIcon['props'] as Map)['icon'], 'add');
      expect((withIcon['props'] as Map)['semanticLabel'], 'Create a booking');
    },
  );

  test('all variants support disabled state and optional literal colors', () {
    for (final builder in [
      MpFloatingActionButton.new,
      MpFloatingActionButton.small,
      MpFloatingActionButton.large,
    ]) {
      final props =
          builder(
                icon: 'edit',
                semanticLabel: 'Edit',
                onPressed: action,
                enabled: false,
                backgroundColor: '#123456',
                foregroundColor: '#FFABCDEF',
              ).toJson()['props']
              as Map;
      expect(props['enabled'], false);
      expect(props['backgroundColor'], '#123456');
      expect(props['foregroundColor'], '#FFABCDEF');
    }
    final props =
        MpFloatingActionButton.extended(
              label: 'Book',
              onPressed: action,
              enabled: false,
              backgroundColor: '#123456',
              foregroundColor: '#FFABCDEF',
            ).toJson()['props']
            as Map;
    expect(props['enabled'], false);
    expect(props['backgroundColor'], '#123456');
    expect(props['foregroundColor'], '#FFABCDEF');
  });

  test(
    'authoring rejects invalid icons, empty or oversized text and colors',
    () {
      for (final builder in [
        MpFloatingActionButton.new,
        MpFloatingActionButton.small,
        MpFloatingActionButton.large,
      ]) {
        for (final icon in ['', 'notAnIcon', '{{state.icon}}']) {
          expect(
            () => builder(icon: icon, semanticLabel: 'Add', onPressed: action),
            throwsArgumentError,
          );
        }
        for (final text in ['', '   ', 'x' * 513]) {
          expect(
            () => builder(icon: 'add', semanticLabel: text, onPressed: action),
            throwsArgumentError,
          );
        }
        expect(
          () => builder(
            icon: 'add',
            semanticLabel: 'Add',
            onPressed: action,
            backgroundColor: 'red',
          ),
          throwsArgumentError,
        );
        expect(
          () => builder(
            icon: 'add',
            semanticLabel: 'Add',
            onPressed: action,
            foregroundColor: '{{state.color}}',
          ),
          throwsArgumentError,
        );
      }
      for (final text in ['', '   ', 'x' * 513]) {
        expect(
          () => MpFloatingActionButton.extended(label: text, onPressed: action),
          throwsArgumentError,
        );
        expect(
          () => MpFloatingActionButton.extended(
            label: 'Book',
            semanticLabel: text,
            onPressed: action,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => MpFloatingActionButton.extended(
          label: 'Book',
          icon: 'unknown',
          onPressed: action,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpFloatingActionButton.extended(
          label: 'Book',
          onPressed: action,
          backgroundColor: '#ABC',
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'standalone namespace is exported through the pure-Dart public barrel',
    () {
      final buttons = MpFloatingActionButton.new;
      expect(
        buttons(icon: 'add', semanticLabel: 'Add', onPressed: action),
        isA<MpNode>(),
      );
      expect(
        MpFloatingActionButton.extended(label: 'Book', onPressed: action).type,
        'floatingActionButton',
      );
    },
  );
}
