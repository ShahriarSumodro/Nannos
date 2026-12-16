import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';
import '../services/session.dart';
import '../widgets/nannos_flat.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _S();
}

class _Page {
  const _Page(this.title, this.text, this.expr, this.bg, this.cfg);
  final String title, text;
  final Expression expr;
  final Color bg;
  final Map<String, String> cfg;
}

const _pages = [
  _Page('Hi, I\'m Nannos!', 'Your tiny desk buddy. I blink, I giggle, and I definitely have feelings.', Expression.happy, C.butter, {}),
  _Page('Let\'s play together', 'Chess, checkers, tic tac toe and Connect Four. I\'ll watch your screen and react to every move.', Expression.thinking, C.lilac,
      {'body': 'mint', 'outfit': 'overalls', 'outfitColor': 'denim', 'eyes': 'pill', 'eyeColor': 'lime'}),
  _Page('Stay focused', 'Start a Pomodoro and I\'ll keep you company — quietly. Then we celebrate your break.', Expression.lookDown, C.mint,
      {'body': 'lilac', 'outfit': 'scarf', 'outfitColor': 'mustard', 'eyes': 'round', 'eyeColor': 'violet'}),
  _Page('Pair in seconds', 'Switch me on and the app finds me over Bluetooth. No Nannos yet? You can still play.', Expression.love, C.blush,
      {'body': 'sky', 'outfit': 'tshirt', 'outfitColor': 'snow', 'eyes': 'heart', 'eyeColor': 'pink'}),
];

class _S extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final p = _pages[_i];
    final last = _i == _pages.length - 1;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      color: p.bg,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.read<Session>().finishOnboarding(),
                  child: const Text('Skip', style: TextStyle(color: C.ink, fontWeight: FontWeight.w700)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (_, i) {
                    final pg = _pages[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          NannosFlat(config: NannosConfig({...NannosConfig.defaults.values, ...pg.cfg}), expression: pg.expr, width: 220),
                          const SizedBox(height: 40),
                          Text(pg.title, style: display(36), textAlign: TextAlign.center),
                          const SizedBox(height: 14),
                          Text(pg.text, style: const TextStyle(fontSize: 17, height: 1.45, color: C.ink), textAlign: TextAlign.center),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var k = 0; k < _pages.length; k++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: k == _i ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(color: k == _i ? C.ink : C.ink.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(8)),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => last
                        ? context.read<Session>().finishOnboarding()
                        : _pc.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic),
                    child: Text(last ? 'Get started' : 'Next'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
