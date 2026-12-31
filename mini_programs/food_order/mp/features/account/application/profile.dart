import 'package:mini_program_ui/mini_program_ui.dart';

class ProfileEditor extends MpCubit {
  ProfileEditor() : super(namespace: 'local.profile');
  late final dirty = field<bool>('dirty', initialValue: false);
  late final name = field<String>('name', initialValue: '');
  MpAction save() => MpAction.sequence([
    const MpResource('saveProfile', 'profile').post({'name': name.bind()}),
    emit(dirty, false),
    MpRouter.pop(result: {'updated': true}),
  ]);
}

final profileEditor = ProfileEditor();
