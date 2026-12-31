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
        screen: () => MpColumn(
          children: [
            MpHeading('LaTeX layout demo'),
            MpRichText(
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
            MpHeading('Display equation', level: 2),
            MpFormula(
              r'\sum_{n=1}^{\infty}\frac{1}{n^2}=\frac{\pi^2}{6}',
              fontSize: 24,
            ),
          ],
        ),
      ),
    ],
  ),
  arguments: arguments,
);

MpNode _sample(String label, num width) => MpPadding(
  bottom: 16,
  child: MpColumn(
    children: [
      MpText(label, weight: MpFontWeight.bold),
      MpAlign(
        alignment: 'topLeft',
        child: MpContainer(
          width: width,
          backgroundColor: '#EFF6F3',
          child: MpMathText(_paragraph, fontSize: 18, color: '#155E54'),
        ),
      ),
    ],
  ),
);
