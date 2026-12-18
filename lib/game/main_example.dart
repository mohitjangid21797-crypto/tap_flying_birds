import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'rewarded_ads.dart';
import 'rewarded_button.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RewardedExampleApp());
}

class RewardedExampleApp extends StatefulWidget {
  const RewardedExampleApp({super.key});

  @override
  State<RewardedExampleApp> createState() =>
      _RewardedExampleAppState();
}

class _RewardedExampleAppState
    extends State<RewardedExampleApp> {
  final RewardedAds ads = RewardedAds();

  int diamonds = 0;

  @override
  void initState() {
    super.initState();
    ads.initialize();
  }

  void grantDiamond(RewardItem reward) {
    // Demo balance. Connect your game's saved wallet here.
    if (!mounted) return;

    setState(() => diamonds += 1);
  }

  @override
  void dispose() {
    ads.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Tap Flying Bird'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Diamonds: $diamonds'),
              const SizedBox(height: 16),
              RewardedButton(
                ads: ads,
                onReward: grantDiamond,
              ),
            ],
          ),
        ),
      ),
    );
  }
}