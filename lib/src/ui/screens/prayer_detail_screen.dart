import 'package:flutter/material.dart';

import '../../models/prayer.dart';
import '../step_text.dart';
import '../tv_navigation.dart';
import 'prayer_about_screen.dart';

class PrayerDetailScreen extends StatelessWidget {
  const PrayerDetailScreen({super.key, required this.prayer});

  final Prayer prayer;

  @override
  Widget build(BuildContext context) {
    final lang = contentLanguage(context);
    final tv = MediaQuery.navigationModeOf(context) == NavigationMode.directional;
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(height: 1.5);
    return Scaffold(
      appBar: AppBar(title: Text(prayer.titleFor(lang))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AboutPrayerButton(prayer: prayer),
                const SizedBox(height: 8),
                if (tv)
                  // On TV the D-pad moves from paragraph to paragraph, so a long
                  // prayer (the Litany) scrolls as it goes (T-05).
                  for (final (i, part) in prayer.textFor(lang).split('\n\n').indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TvReadable(
                        autofocus: i == 0,
                        child: Text(part, style: style),
                      ),
                    )
                else
                  SelectableText(prayer.textFor(lang), style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
