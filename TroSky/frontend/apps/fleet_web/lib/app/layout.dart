/// Layout widths from the admin design in the Figma Make code
/// (`AdminDesigns.tsx`): the fleet web app is derived from it (decision 35).
abstract final class FleetLayout {
  /// A:Shell, the sidebar: `aside { width: 240 }`.
  static const double sidebarWidth = 240;

  /// A:Login, the sign-in column: `width: 420`. Dialogs use it too.
  static const double formWidth = 420;

  /// The bright logo at A:Shell's height (28).
  static const double sidebarLogoWidth = 28 * 611 / 277;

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

  /// A list's search and status sit side by side from here.
  static const double filterRowFrom = 560;

  /// The map on Overview.
  static const double mapHeight = 320;

  /// V4 and V6 (`VehicleOwnerDesigns.tsx`): a fleet's colour dot,
  /// `width: 8, height: 8`.
  static const double dot = 8;

  /// V4's share bar under each fleet: `height: 4`.
  static const double shareBar = 4;

  /// V7's avatar: `width: 64, height: 64`.
  static const double avatar = 64;

  /// V7's avatar ring: `border: '2px solid …'`.
  static const double avatarRing = 2;

  /// The label column of a label/value row (V7's settings rows).
  static const double labelColumn = 120;

  /// One alert row (V6): two lines of text and the chip, at least.
  static const double alertRow = 56;
}
