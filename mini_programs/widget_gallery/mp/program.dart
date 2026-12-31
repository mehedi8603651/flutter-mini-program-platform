import 'package:mini_program_ui/mini_program_ui.dart';

class Counter extends MpBloc {
  Counter() : super(namespace: 'demo');
  late final count = field<int>('count', initialValue: 0);
  final change = const MpEvent<int>('change');
  @override
  void configure() =>
      on(change, (event) => emit(count, count.value + event.value));
}

final counter = Counter();
final sections = <String, (String, MpNode Function())>{
  'type': ('Typography & layout', typography),
  'controls': ('Buttons & feedback', controls),
  'motion': ('Gestures & animation', motion),
  'state': ('Forms & live state', state),
  'device': ('Android tools', device),
  'storage': ('Cache & storage', storage),
};
final program = MpProgram(
  initialRoute: '/',
  routes: [
    MpRoute(
      name: 'home',
      path: '/',
      screen: () => page('Widget Gallery', [
        MpText('Explore each example on your phone.', color: '#5B6376'),
        for (final entry in sections.entries)
          MpButton(
            label: entry.value.$1,
            onPressed: MpRouter.pushNamed(entry.key),
            backgroundColor: '#343284',
            foregroundColor: '#FFFFFF',
            borderRadius: 14,
          ),
      ], back: false),
    ),
    for (final e in sections.entries)
      MpRoute(name: e.key, path: '/${e.key}', screen: e.value.$2),
  ],
);
MpNode page(String name, List<MpWidget> body, {bool back = true}) => MpPage(
  child: MpScrollView(
    paddingAll: 18,
    child: MpColumn(
      spacing: 16,
      children: [
        if (back) MpChip(label: 'Back', action: MpRouter.pop()),
        MpHeading(name, fontSize: 25, color: '#27245B'),
        ...body,
      ],
    ),
  ),
);
MpNode typography() => page('Typography & layout', [
  MpText('স্বাগতম · Welcome · 欢迎', fontSize: 20, weight: MpFontWeight.bold),
  MpText(
    'Long lines wrap automatically. Adjust system text size and rotate your phone to compare.',
  ),
  MpGrid(
    columns: 2,
    childAspectRatio: 1.5,
    children: [
      for (final c in ['#E3F2FF', '#FFEDD5', '#DCFCE7', '#F1E7FF'])
        MpContainer(
          backgroundColor: c,
          borderRadius: 16,
          child: MpCenter(child: MpText(c)),
        ),
    ],
  ),
  MpTheme(
    colors: {'primary': '#27245B'},
    child: MpContainer(
      paddingAll: 16,
      backgroundColor: '#27245B',
      borderRadius: 18,
      child: MpText('Night palette', color: '#FFFFFF'),
    ),
  ),
  MpImage.network(
    'https://mehedi8603651.github.io/flutter-mini-program-platform/images/pack.png',
    height: 150,
    fit: MpImageFit.contain,
    semanticLabel: 'Trail pack',
    placeholder: MpText('Loading image…'),
    error: MpText('Image unavailable'),
  ),
  MpFormula(r'\frac{x^2+3x+2}{x+1}'),
]);
MpNode motion() => page('Gestures & animation', [
  MpText('Tap to enlarge the circles. Double tap to reset.'),
  MpInitialize(
    actions: [MpState.setDefault('zoom', 1)],
    child: MpGesture(
      semanticLabel: 'Interactive circles',
      onTap: MpState.set('zoom', 1.3),
      onDoubleTap: MpState.set('zoom', 1),
      child: MpContainer(
        paddingAll: 32,
        child: MpAnimatedScale(
          scale: '{{state.zoom}}',
          child: MpTransform(
            rotationDegrees: 15,
            child: MpCanvas(
              width: 180,
              commands: [
                MpDraw.circle(x: 35, y: 42, radius: 25, fill: '#6C5CE7'),
                MpDraw.circle(x: 65, y: 58, radius: 25, fill: '#FF935D'),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
]);
MpNode state() => page('Forms & live state', [
  counter.mount(
    counter.count.watch(
      MpColumn(
        spacing: 12,
        children: [
          MpText.bind(counter.count, fontSize: 32),
          MpButton(
            label: 'Increment',
            onPressed: counter.add(counter.change(1)),
          ),
          MpSecondaryButton(label: 'Reset', onPressed: counter.count.reset()),
        ],
      ),
    ),
  ),
  MpStateTextField(stateKey: 'name', label: 'Display name', maxLength: 32),
  MpStateBuilder(keys: ['name'], child: MpText('Hello {{state.name}}')),
  MpForm(
    children: [
      MpTextInput(name: 'city', label: 'City'),
      MpCheckbox(name: 'news', label: 'Sample checkbox'),
    ],
  ),
]);
MpNode storage() => page('Cache & storage', [
  MpText('Save a sample value, close the app, then return and read it.'),
  MpButton(
    label: 'Save sample',
    onPressed: MpAction.sequence([
      MpCache.set('sample', 'Saved on this device'),
      MpAction.toast(message: 'Saved'),
    ]),
  ),
  MpButton(
    label: 'Read sample',
    onPressed: MpCache.get('sample', targetState: 'saved'),
  ),
  MpStateBuilder(keys: ['saved'], child: MpText('{{state.saved}}')),
  MpSecondaryButton(
    label: 'Remove sample',
    onPressed: MpAction.sequence([
      MpCache.remove('sample'),
      MpState.set('saved', 'Removed'),
    ]),
  ),
]);
MpNode device() => page('Android tools', [
  MpText(
    'Permission requests start only after a tap. Results stay in this demo session.',
  ),
  for (final (label, action) in [
    ('Haptic feedback', MpVibration.trigger(statusState: 'status')),
    (
      'Copy sample',
      MpClipboard.writeText(
        text: 'Hello from Pocket Store',
        statusState: 'status',
      ),
    ),
    (
      'Scan QR',
      MpQr.scan(targetState: 'scan', statusState: 'status', allowTorch: false),
    ),
    (
      'Take a photo',
      MpCamera.capturePhoto(targetState: 'photo', statusState: 'status'),
    ),
    (
      'Approximate location',
      MpLocation.getCurrent(
        timeout: const Duration(seconds: 12),
        targetState: 'place',
        statusState: 'status',
      ),
    ),
  ])
    MpButton(label: label, onPressed: action),
  MpStateBuilder(keys: ['status'], child: MpText('Status · {{state.status}}')),
  MpQr.generate(value: 'Pocket Store', size: 160),
]);
MpNode controls() => page('Buttons & feedback', [
  MpResponsive(
    compact: MpText('Compact layout'),
    medium: MpText('Medium layout'),
    expanded: MpText('Expanded layout'),
  ),
  MpStack(
    children: [
      MpContainer(
        height: 100,
        backgroundColor: '#D9D7FA',
        borderRadius: 20,
        child: MpCenter(child: MpText('Stack & position')),
      ),
      MpPositioned(top: 8, right: 10, child: MpChip(label: 'New')),
    ],
  ),
  MpButton(
    label: 'Disabled',
    enabled: false,
    onPressed: MpAction.toast(message: 'Disabled'),
  ),
  MpButton(
    label: 'Pending',
    loading: true,
    loadingChild: MpText('Saving…'),
    onPressed: MpAction.toast(message: 'Saving'),
  ),
  MpButton(
    semanticLabel: 'Show dialog',
    child: MpText('Open dialog', weight: MpFontWeight.bold),
    onPressed: MpDialog.show(
      title: 'Pocket Store',
      message: 'This is a local dialog.',
    ),
  ),
  MpProgress(value: 0.65, label: '65%'),
  MpForm(
    id: 'preferences',
    children: [
      MpDropdown(
        name: 'size',
        label: 'Choose size',
        initialValue: 'm',
        required: true,
        options: const [
          MpOption(value: 's', label: 'Small'),
          MpOption(value: 'm', label: 'Medium'),
        ],
      ),
      MpRadioGroup(
        name: 'theme',
        label: 'Sample preference',
        options: const [
          MpOption(value: 'light', label: 'Light'),
          MpOption(value: 'dark', label: 'Dark'),
        ],
      ),
    ],
  ),
  MpText('Required input · enter at least three letters'),
  MpForm(
    id: 'validation',
    children: [
      MpTextInput(
        name: 'sample',
        label: 'Sample',
        required: true,
        minLength: 3,
      ),
    ],
  ),
]);
