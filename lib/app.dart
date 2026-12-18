import 'package:bid_to_brawl/core/constants.dart';
import 'package:bid_to_brawl/core/theme.dart';
import 'package:flutter/widgets.dart';

class BidToBrawlApp extends StatelessWidget {
  const BidToBrawlApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
        color: const Color(colorInk),
        debugShowCheckedModeBanner: false,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: const Color(colorInk),
            child: Center(
              child: DefaultTextStyle(
                style: gameTextStyles.display.copyWith(
                  color: const Color(colorActiveGold),
                  fontSize: 64,
                ),
                child: const Text('Bid to Brawl'),
              ),
            ),
          ),
        ),
      );
}
