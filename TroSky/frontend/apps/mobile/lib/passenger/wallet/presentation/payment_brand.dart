// The logo and name of a saved payment method's network, shared by the
// Wallet (P-17) and Top up (P-18) screens so both show the same brand.

import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';

/// The network's name, e.g. "MTN MoMo".
String paymentBrandName(AppLocalizations l10n, PaymentChannel channel) =>
    switch (channel) {
      PaymentChannel.mtnMomo => l10n.walletBrandMtnMomo,
      PaymentChannel.telecelCash => l10n.walletBrandTelecelCash,
      PaymentChannel.airteltigoMoney => l10n.walletBrandAirteltigo,
      PaymentChannel.card => l10n.walletBrandVisa,
      PaymentChannel.wallet => l10n.walletBrandWallet,
      PaymentChannel.cash => l10n.payCash,
    };

/// The network's official logo (owner, 17 Dec 2026), or a coloured tile
/// with its initial for a network whose logo the app doesn't carry.
class PaymentMethodLogo extends StatelessWidget {
  const PaymentMethodLogo(this.channel, {super.key});

  final PaymentChannel channel;

  @override
  Widget build(BuildContext context) {
    if (_officialLogo(channel) case final brand?) {
      return TroskyPaymentBrandLogo(brand);
    }
    final color = _tileColor(channel);
    final onColor = color.computeLuminance() > 0.6
        ? TroskyColors.ink
        : TroskyColors.white;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(TroskyRadii.r8),
      ),
      alignment: Alignment.center,
      child: Text(
        _initial(channel),
        style: TroskyTypography.body13SemiBold.copyWith(color: onColor),
      ),
    );
  }
}

PaymentBrand? _officialLogo(PaymentChannel channel) => switch (channel) {
  PaymentChannel.mtnMomo => PaymentBrand.mtnMomo,
  PaymentChannel.telecelCash => PaymentBrand.telecelCash,
  PaymentChannel.card => PaymentBrand.visa,
  PaymentChannel.airteltigoMoney ||
  PaymentChannel.wallet ||
  PaymentChannel.cash => null,
};

Color _tileColor(PaymentChannel channel) => switch (channel) {
  PaymentChannel.mtnMomo => TroskyColors.mtnYellow,
  PaymentChannel.telecelCash ||
  PaymentChannel.airteltigoMoney => TroskyColors.telecelRed,
  PaymentChannel.card => TroskyColors.visaNavy,
  PaymentChannel.wallet => TroskyColors.navyDeep,
  PaymentChannel.cash => TroskyColors.green,
};

String _initial(PaymentChannel channel) => switch (channel) {
  PaymentChannel.mtnMomo => 'M',
  PaymentChannel.telecelCash => 'T',
  PaymentChannel.airteltigoMoney => 'A',
  PaymentChannel.card => 'V',
  PaymentChannel.wallet => 'W',
  PaymentChannel.cash => 'C',
};
