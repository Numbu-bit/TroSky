/// Layout widths from the admin design in the Figma Make code
/// (`AdminDesigns.tsx`): the fleet web app is derived from it (decision 35).
abstract final class FleetLayout {
  /// A:Shell, the sidebar: `aside { width: 240 }`.
  static const double sidebarWidth = 240;

  /// A:Login, the sign-in column: `width: 420`. Dialogs use it too.
  static const double formWidth = 420;

  /// Narrower than the sidebar and the widest table (A:Fleet's five
  /// columns), the sidebar becomes the D1 tab bar.
  static const double tabBarBelow = 900;

  /// A:Overview, the KPI icon tile: `width: 40, height: 40`.
  static const double kpiTile = 40;

  /// Icons that sit beside `TroskyIcons.vehicle` (lucide, 22 px, P-16), so
  /// a row of them matches: the nav items and the KPI tiles.
  static const double iconSize = 22;

  /// The P4 field height that `TroskyInputField` uses (54 px), for the
  /// dropdown that sits in the same forms.
  static const double fieldHeight = 54;
}
