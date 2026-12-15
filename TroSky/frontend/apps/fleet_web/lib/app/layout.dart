/// Layout widths from the admin design in the Figma Make code
/// (`AdminDesigns.tsx`): the fleet web app is derived from it (decision 35).
abstract final class FleetLayout {
  /// A:Shell, the sidebar: `aside { width: 240 }`.
  static const double sidebarWidth = 240;

  /// A:Login, the sign-in column: `width: 420`. Dialogs use it too.
  static const double formWidth = 420;

  /// Narrower than the sidebar and the widest table (A:Fleet's five
  /// columns), the sidebar moves into a drawer.
  static const double drawerBelow = 900;
}
