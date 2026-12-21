import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
 test('schema 2 emits nested slots and loading state', () {
 final button=Mp.button(child: Mp.text('Buy'),loading: '{{state.busy}}',loadingChild: Mp.text('Pending'),action: Mp.router.pop(),style: const MpButtonStyle(pressedColor:'#234567'));
 final json=MpProgram(screens:{'home':()=>button}).buildScreensJson()['home']!;
 expect(json['schemaVersion'],2);
 expect(button.props['loading'],'{{state.busy}}');
 expect((button.props['slots'] as Map).keys,containsAll(['child','loadingChild']));
 });
 test('ambiguous button and invalid animation are rejected',(){
 expect(()=>Mp.button(label:'Buy',child:Mp.text('Buy'),action: Mp.router.pop()),throwsArgumentError);
 expect(()=>Mp.animatedScale(scale: -1,child:Mp.text('x')), throwsArgumentError);
 });
}
