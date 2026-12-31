import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../application/profile.dart';

MpNode login() => page('Sign in to continue', [
  MpText('Demo only. Use shopper@example.test and password demo1234.'),
  MpAuthBuilder(
    signedOut: button('Sign in', MpAuth.showEmailAuth()),
    signedIn: button('Continue', MpRouter.resume()),
    loading: MpText('Checking session…'),
    error: button('Try again', MpAuth.showEmailAuth()),
  ),
]);

MpNode profile() => page('My profile', [
  request('profile', 'profile', MpHeading('{{backend.profile.data.name}}')),
  button('Edit profile', MpRouter.pushNamed('edit')),
  MpAuthBuilder(
    signedIn: button('Sign out', MpAuth.signOut(), light: true),
    signedOut: MpText('Demo shopper'),
  ),
], back: false);

MpNode editProfile() => page('Edit profile', [
  MpStateTextField(
    stateKey: profileEditor.name.key,
    label: 'Display name',
    maxLength: 40,
    onChanged: profileEditor.emit(profileEditor.dirty, true),
    decoration: MpInputDecoration(
      prefix: MpIcon('person'),
      focusedBorderColor: '#176145',
    ),
  ),
  button('Save', profileEditor.save()),
], controller: profileEditor);
