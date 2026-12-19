// ভাষা বাছার ছোট ক্যাপসুল (অনুবাদ-আইকন + বাং / EN / عر) — রোজা সেটিংসে তারিখ, মাস ও বারের জন্য আলাদা আলাদা।
// নকশা: হালকা সবুজ বর্ডারের গোল ক্যাপসুল; বাছাই করা অংশ গাঢ় সবুজ ভরাট, সাদা লেখা।
import 'package:flutter/material.dart';

class LangPill extends StatelessWidget {
  /// 0 = বাংলা, 1 = English, 2 = আরবি (Lang.index-এর সাথে মেলে)
  final int value;
  final ValueChanged<int> onChanged;
  final bool allowArabic;
  const LangPill({super.key, required this.value, required this.onChanged, this.allowArabic = true});

  static const _labels = ['বাং', 'EN', 'عر'];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final border = dark ? cs.primary.withAlpha(150) : const Color(0xFF8FCBA8);
    final fill = dark ? cs.primary : const Color(0xFF17814F);
    final n = allowArabic ? 3 : 2;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 6),
            child: Icon(Icons.translate, size: 20, color: dark ? cs.primary : const Color(0xFF17814F)),
          ),
          for (var i = 0; i < n; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minWidth: 52),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == i ? fill : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: value == i ? FontWeight.w700 : FontWeight.w600,
                    color: value == i ? (dark ? cs.onPrimary : Colors.white) : cs.onSurface.withAlpha(190),
                  ),
                  child: Text(_labels[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
