# Mini Program LaTeX

Enable LaTeX from an embedded Flutter host's directory.

```powershell
miniprogram host capability init latex
flutter pub get
```

The installer adds the KaTeX dependency, a Dart renderer, and its registration
in the generated host setup. Rebuild the host once to include the renderer.
Hosts with custom setup can pass a `MiniProgramLatexRenderer` to
`MiniProgramConfig.latexRenderer` and advertise `CapabilityIds.renderLatex`
in the capability registry and delivery context.

Declare `"render.latex"` in the mini-program manifest's
`requiredCapabilities` when its screens depend on typeset math. A host
without the capability uses the manifest's unsupported-capability flow.

```dart
MpMathText(
  'এখানে প্রথম ফাংশনটি হলো।\n'
  r'যেমন \(f(x)=\frac{x^2+3x+2}{x+1}+\sqrt{x^2+4}\) যা একটি জটিল ফাংশন।',
  fontSize: 20,
  lineHeight: 1.4,
)

MpFormula(r'\frac{x+1}{2}', fontSize: 24)
```

Use `\(...\)` to delimit inline TeX in `MpMathText` and a bare
expression in `MpFormula`. Prose wraps and explicit newlines are
preserved. When an equation needs its own line, it can be swiped
horizontally if it exceeds the available width. Both widgets support
`size`, `color`, `weight`, `align`, and typography `variant`.
Use a whole-value binding such as `{{state.question}}` for dynamic LaTeX.

Build and verify the demo from the platform repository root.

```powershell
miniprogram artifact build --mini-program-root mini_programs/latex_demo
miniprogram artifact verify --mini-program-root mini_programs/latex_demo
```
