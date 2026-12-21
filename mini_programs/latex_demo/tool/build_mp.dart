import 'package:mini_program_ui/mini_program_ui.dart';

const _paragraph =
    'এখানে প্রথম ফাংশনটি হলো।\n'
    r'যেমন \(f(x)=\frac{x^2+3x+2}{x+1}+\sqrt{x^2+4}\) যা একটি জটিল ফাংশন।';

Future<void> main(List<String> arguments) => writeMpBuildOutput(
  MpProgram(
    initialRoute: '/home',
    routes: [
      MpRoute(
        name: 'home',
        path: '/home',
        screenId: 'latex_home',
        screen: () => Mp.column(
          children: [
            Mp.heading('LaTeX layout demo'),
            Mp.richText(
              spans: const [
                MpTextSpan(
                  text: 'উদাহরণ ',
                  style: MpTextStyle(weight: MpFontWeight.bold),
                ),
                MpTextSpan(
                  text: 'Equation layout',
                  style: MpTextStyle(color: '#155E54'),
                ),
              ],
            ),
            _sample('Inline equation', 560),
            _sample('Following text on a new line', 410),
            _sample('Equation on its own line', 235),
            _sample('Swipe the equation', 164),
            Mp.heading('Display equation', level: 2),
            Mp.formula(
              r'\sum_{n=1}^{\infty}\frac{1}{n^2}=\frac{\pi^2}{6}',
              size: 24,
            ),
          ],
        ),
      ),
    ],
  ),
  arguments: arguments,
);

MpNode _sample(String label, num width) => Mp.padding(
  bottom: 16,
  child: Mp.column(
    children: [
      Mp.text(label, weight: 'bold'),
      Mp.align(
        alignment: 'topLeft',
        child: Mp.container(
          width: width,
          backgroundColor: '#EFF6F3',
          child: Mp.mathText(_paragraph, size: 18, color: '#155E54'),
        ),
      ),
    ],
  ),
);
