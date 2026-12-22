import 'package:flutter/widgets.dart';

import '../tokens/trosky_colors.dart';

/// Puts everything below it in the light or the dark look (decision 85).
///
/// Wrap the app in it, above `MaterialApp`, and build the theme inside
/// [builder] with `TroskyTheme.current()`. Changing [dark] redraws the whole
/// app and keeps its state: the screen, the scroll and what was typed.
class TroskyAppearanceScope extends StatefulWidget {
  const TroskyAppearanceScope({
    super.key,
    required this.dark,
    required this.builder,
  });

  final bool dark;
  final WidgetBuilder builder;

  @override
  State<TroskyAppearanceScope> createState() => _TroskyAppearanceScopeState();
}

class _TroskyAppearanceScopeState extends State<TroskyAppearanceScope> {
  @override
  void initState() {
    super.initState();
    TroskyColors.useDark(widget.dark);
  }

  @override
  void didUpdateWidget(TroskyAppearanceScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dark == widget.dark) return;
    TroskyColors.useDark(widget.dark);
    // The roles are plain getters, so nothing below knows they changed:
    // const widgets would keep their old colours. Elements can't be marked
    // from here, in the middle of a build, so the next frame redraws them.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.visitChildElements(_redraw);
    });
  }

  static void _redraw(Element element) {
    element
      ..markNeedsBuild()
      ..visitChildren(_redraw);
    if (element is RenderObjectElement) element.renderObject.markNeedsPaint();
  }

  @override
  void dispose() {
    TroskyColors.useDark(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
