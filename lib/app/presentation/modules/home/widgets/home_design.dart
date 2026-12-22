import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HomeDesign {
  HomeDesign(BuildContext context)
    : dark = Theme.of(context).brightness == Brightness.dark;

  final bool dark;
  static const blue = Color(0xff1e40af);
  static const cyan = Color(0xff06b6d4);
  static const violet = Color(0xff8b5cf6);
  static const green = Color(0xff10b981);
  static const rose = Color(0xfff43f5e);
  static const amber = Color(0xfff59e0b);

  Color tone(int light, int night) => Color(dark ? night : light);
  Color get background => tone(0xfff8f9fc, 0xff12131a);
  Color get surface => tone(0xffffffff, 0xff1e1f26);
  Color get low => tone(0xfff4f2fc, 0xff1a1b22);
  Color get container => tone(0xffeeedf7, 0xff1e1f26);
  Color get high => tone(0xffe8e7f1, 0xff282a31);
  Color get ink => tone(0xff1a1b22, 0xffe3e1eb);
  Color get muted => tone(0xff444653, 0xffc4c5d5);
  Color get outline => tone(0xffc4c5d5, 0xff444653);
  Color get primary => tone(0xff1e40af, 0xffb8c4ff);
  Color get purple => tone(0xffe9ddff, 0xff5516be);
  Color get onPurple => tone(0xff23005c, 0xffe9ddff);
  Color get goal => tone(0xffffeede, 0xff653e00);
  Color get onGoal => tone(0xff2a1700, 0xffffeede);
  Color get income => tone(0xffbeffdb, 0xff005236);
  Color get onIncome => tone(0xff002113, 0xffbeffdb);
  Color get error => tone(0xffffdadb, 0xff92002a);
  Color get onError => tone(0xff40000d, 0xffffdadb);

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  String money(num value, bool visible) =>
      visible ? _currency.format(value) : 'R\$ •••••';

  TextStyle style(
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double spacing = 0,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color ?? ink,
    letterSpacing: spacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get body => style(12, 16, color: muted, spacing: .1);
  TextStyle get label => style(12, 16, weight: FontWeight.w600, spacing: .2);
  TextStyle get labelLarge =>
      style(14, 18, weight: FontWeight.w600, spacing: .1);
  TextStyle get title => style(16, 22, weight: FontWeight.w600);
  TextStyle get heading =>
      style(18, 24, weight: FontWeight.w600, spacing: -.15);
  TextStyle get headline =>
      style(24, 30, weight: FontWeight.w700, spacing: -.25);
  TextStyle get badge => style(11, 14, weight: FontWeight.w600, spacing: .25);

  BoxDecoration panel({
    double radius = 16,
    Color? color,
    Color? border,
    bool outlined = true,
    bool shadow = false,
  }) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    border: outlined ? Border.all(color: border ?? outline) : null,
    boxShadow: shadow
        ? const [
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ]
        : null,
  );
}

Widget homeIcon(
  IconData icon,
  Color fill,
  Color ink, {
  double size = 40,
  double iconSize = 20,
  double? radius,
}) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius ?? size / 2),
  ),
  alignment: Alignment.center,
  child: Icon(icon, color: ink, size: iconSize),
);

class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading(
    this.title, {
    super.key,
    this.dot,
    required this.onPressed,
    this.action = 'Gerenciar',
  });

  final String title;
  final Color? dot;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Row(
      children: [
        if (dot case final color?) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(child: Text(title, style: design.heading)),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: design.primary,
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Text(action, style: design.label.copyWith(color: design.primary)),
              const Icon(Icons.chevron_right, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

Widget homeTotal(HomeDesign design, String title, String value) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  decoration: design.panel(radius: 12, color: design.low, outlined: false),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(title, style: design.body)),
      const SizedBox(width: 8),
      Flexible(
        child: Text(value, textAlign: TextAlign.end, style: design.labelLarge),
      ),
    ],
  ),
);

Widget homeEmpty(
  HomeDesign design,
  String message,
  IconData icon,
  Color iconFill,
  Color iconColor, {
  String? title,
}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: design.panel(radius: 20),
  child: Row(
    spacing: 12,
    children: [
      homeIcon(icon, iconFill, iconColor),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) Text(title, style: design.label),
            Text(message, style: design.body),
          ],
        ),
      ),
    ],
  ),
);

Widget homeSegments(
  HomeDesign design,
  List<String> labels,
  int selected,
  ValueChanged<int>? onChanged, {
  double height = 36,
}) => Container(
  padding: const EdgeInsets.all(4),
  decoration: design.panel(radius: 12, color: design.container),
  child: Row(
    spacing: 4,
    children: [
      for (var index = 0; index < labels.length; index++)
        Expanded(
          child: Semantics(
            selected: index == selected,
            child: DecoratedBox(
              decoration: design.panel(
                radius: 8,
                color: index == selected
                    ? (design.dark ? design.high : design.surface)
                    : Colors.transparent,
                outlined: false,
                shadow: index == selected,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onChanged == null ? null : () => onChanged(index),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: height),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: Text(
                          labels[index],
                          textAlign: TextAlign.center,
                          style: design.label.copyWith(
                            color: index == selected
                                ? design.ink
                                : design.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  ),
);
