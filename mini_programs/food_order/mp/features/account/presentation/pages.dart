import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../application/profile.dart';

MpNode login() => page('Sign in to continue', [
  Mp.text('Demo only. Use shopper@example.test and password demo1234.'),
  Mp.authBuilder(
    signedOut: button('Sign in', Mp.auth.showEmailAuth()),
    signedIn: button('Continue', Mp.router.resume()),
    loading: Mp.text('Checking session…'),
    error: button('Try again', Mp.auth.showEmailAuth()),
  ),
]);

MpNode profile() => page('My profile', [
  request('profile', 'profile', Mp.heading('{{backend.profile.data.name}}')),
  button('Edit profile', Mp.router.pushNamed('edit')),
  Mp.authBuilder(
    signedIn: button('Sign out', Mp.auth.signOut(), light: true),
    signedOut: Mp.text('Demo shopper'),
  ),
], back: false);

MpNode editProfile() => page('Edit profile', [
  Mp.stateTextField(
    stateKey: profileEditor.name.key,
    label: 'Display name',
    maxLength: 40,
    onChanged: profileEditor.emit(profileEditor.dirty, true),
    decoration: MpInputDecoration(
      prefix: Mp.icon('person'),
      focusedBorderColor: '#176145',
    ),
  ),
  button('Save', profileEditor.save()),
], controller: profileEditor);
