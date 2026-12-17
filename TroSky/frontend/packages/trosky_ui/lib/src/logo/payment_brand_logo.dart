import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tokens/trosky_borders.dart';
import '../tokens/trosky_colors.dart';
import '../tokens/trosky_radii.dart';
import '../tokens/trosky_spacing.dart';

/// A payment network whose own logo TroSky shows.
enum PaymentBrand { mtnMomo, telecelCash, visa }

/// The network's logo in a rounded square, for payment method rows.
///
/// The files come from the brands' own sites (owner's request, 17 Dec 2026):
/// MTN MoMo's app mark from mtn.com.gh, Telecel's "t" from telecelgroup.com
/// and Visa's 2021 wordmark (public domain, Wikimedia Commons). They are
/// trademarks of their owners: show them only next to that way to pay, and
/// never recolour or redraw them. See docs/design-decisions.md.
class TroskyPaymentBrandLogo extends StatelessWidget {
  const TroskyPaymentBrandLogo(this.brand, {super.key, this.size = 40});

  final PaymentBrand brand;
  final double size;

  static const String package = 'trosky_ui';
  static const String mtnMomoAsset = 'assets/brands/mtn_momo.png';
  static const String telecelAsset = 'assets/brands/telecel.png';
  static const String visaAsset = 'assets/brands/visa.svg';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(TroskyRadii.r8);
    final Widget logo = switch (brand) {
      // The MoMo mark is a full square: it fills the tile.
      PaymentBrand.mtnMomo => Image.asset(
        mtnMomoAsset,
        package: package,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
      PaymentBrand.telecelCash => Padding(
        padding: const EdgeInsets.all(TroskySpacing.s8),
        child: Image.asset(
          telecelAsset,
          package: package,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
      PaymentBrand.visa => Padding(
        padding: const EdgeInsets.all(TroskySpacing.s4),
        child: SvgPicture.asset(visaAsset, package: package),
      ),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: radius,
          border: brand == PaymentBrand.mtnMomo
              ? null
              : Border.all(color: TroskyColors.border, width: TroskyBorders.w1),
        ),
        child: logo,
      ),
    );
  }
}
