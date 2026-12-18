import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'rewarded_ads.dart';

class RewardedButton extends StatelessWidget {
  const RewardedButton({
    super.key,
    required this.ads,
    required this.onReward,
    this.rewardLabel = 'Watch Ad For 1 Diamond',
  });

  final RewardedAds ads;
  final FutureOr<void> Function(RewardItem) onReward;
  final String rewardLabel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ads,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: ads.ready
                ? () => ads.show(onReward: onReward)
                : null,
            child: Text(
              ads.loading ? 'Loading Ad...' : rewardLabel,
            ),
          ),
          if (ads.error != null) ...[
            Text(
              ads.error!,
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: ads.retry,
              child: const Text('Retry Ad'),
            ),
          ],
          if (ads.privacyOptionsRequired)
            TextButton(
              onPressed: ads.showPrivacyOptions,
              child: const Text('Privacy Options'),
            ),
        ],
      ),
    );
  }
}