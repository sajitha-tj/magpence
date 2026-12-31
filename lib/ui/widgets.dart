import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';

const _tabular = [FontFeature.tabularFigures()];

extension TextStyles on BuildContext {
  TextStyle get muted =>
      TextStyle(fontSize: 13, color: colors.mute, fontFeatures: _tabular);
  TextStyle get title =>
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.ink);
  TextStyle get heading => TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: colors.ink,
  );
  TextStyle get amount => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: colors.ink,
    fontFeatures: _tabular,
  );

  /// Whether the phone's text is so large that two things side by side no
  /// longer fit on a small phone.
  bool get isLargeText => MediaQuery.textScalerOf(this).scale(10) > 12;
}

/// Runs one tap's work at a time, so that a double tap on Save or Remove does
/// not do it twice.
mixin OneAtATime<T extends StatefulWidget> on State<T> {
  bool _busy = false;

  Future<void> once(Future<void> Function() work) async {
    if (_busy) return;
    _busy = true;
    try {
      await work();
    } finally {
      _busy = false;
    }
  }
}

/// A rounded panel with its contents in a column.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.children,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.gap = 12,
  });

  final List<Widget> children;
  final Color? color;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.colors.card,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: children,
      ),
    ),
  );
}

/// Two fields next to each other, or below each other in large text.
class SideBySide extends StatelessWidget {
  const SideBySide(this.first, this.second, {super.key});

  final Widget first, second;

  @override
  Widget build(BuildContext context) => context.isLargeText
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [first, second],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
}

/// Shrinks an amount that would push the text beside it off the screen.
class FitAmount extends StatelessWidget {
  const FitAmount(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
    ),
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

/// An icon button big enough to tap, with a name for screen readers.
class IconTap extends StatelessWidget {
  const IconTap(
    this.icon,
    this.label,
    this.onTap, {
    super.key,
    this.color,
    this.alignment = Alignment.center,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  /// Where the icon is in the area that can be tapped.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    alignment: alignment,
    onPressed: onTap,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    icon: MagIcon(icon, color: color ?? context.colors.ink),
  );
}

/// A row of choices where one is picked.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.bar,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          for (final MapEntry(:key, :value) in options.entries)
            Expanded(
              child: Semantics(
                selected: key == selected,
                button: true,
                child: Material(
                  color: key == selected ? c.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => onPick(key),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      // A longer one in large text stays whole.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: key == selected ? c.ink : c.mute,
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
  }
}

/// A pill that is filled in when it is picked.
class PillChoice extends StatelessWidget {
  const PillChoice(this.label, this.selected, this.onTap, {super.key});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.ink : c.card,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.ink : c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: selected ? c.bg : c.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An icon on a soft square of its own colour.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, this.color, {super.key, this.size = 40});

  final String icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: MagIcon(
        icon,
        color: Color.lerp(
          color,
          dark ? Colors.white : Colors.black,
          dark ? 0.4 : 0.28,
        ),
      ),
    );
  }
}

const _neutral = Color(0xFF7B838F);

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.categoryId, {super.key, this.size = 40});

  /// Null for a transfer.
  final String? categoryId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final category = context.store.category(categoryId);
    return category == null
        ? IconBadge('swap', _neutral, size: size)
        : IconBadge(category.icon, Color(category.color), size: size);
  }
}

Color? colorOfType(BuildContext context, EntryType type) => switch (type) {
  EntryType.income => context.colors.income,
  EntryType.expense => context.colors.expense,
  EntryType.transfer => null,
};

/// The amount with its sign. The symbol is there only when it is not in the
/// [currency] of the app.
String signedAmount(
  BuildContext context,
  EntryType type,
  int amount, [
  Currency? currency,
]) {
  final own = context.store.currency;
  final number = currency == null || currency.code == own.code
      ? formatNumber(amount, own)
      : formatMoney(amount, currency);
  return switch (type) {
    EntryType.income => '+$number',
    EntryType.expense => '−$number',
    EntryType.transfer => number,
  };
}

/// One record in a list.
class EntryTile extends StatelessWidget {
  const EntryTile(
    this.entry, {
    super.key,
    this.onTap,
    this.trailing,
    this.date,
    this.seenFrom,
  });

  final Entry entry;
  final VoidCallback? onTap;

  /// Shown in place of the amount, which then moves to the second line.
  final Widget? trailing;

  /// Said on the second line when the list does not group by date.
  final String? date;

  /// The separate account whose records are listed, so that money moved out of
  /// it is less and money moved in is more.
  final String? seenFrom;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final e = entry;
    final transfer = e.type == EntryType.transfer;
    final category = transfer ? null : store.category(e.categoryId)?.name;
    final account = store.account(e.accountId)?.name ?? '';
    final to = store.account(e.toAccountId)?.name ?? '';
    final left = transfer && seenFrom == e.accountId;
    final arrived = transfer && seenFrom != null && !left;
    final other = left ? to : account;
    // While a transfer waits, only what arrives may be known.
    final showsTo = arrived || transfer && e.amount <= 0;
    final amount = signedAmount(
      context,
      left
          ? EntryType.expense
          : arrived
          ? EntryType.income
          : e.type,
      showsTo ? e.toAmount ?? e.amount : e.amount,
      store.currencyOf(showsTo ? e.toAccountId : e.accountId),
    );
    final original = e.original;
    final title = left || arrived
        ? '${left ? 'To' : 'From'} $other'
        : category ?? 'Transfer';
    final details = [
      if (trailing != null) amount,
      ?date,
      if (left || arrived) ...[
        if (e.note.isNotEmpty) title,
        if (e.toAmount != null)
          left
              ? '${formatMoney(e.toAmount!, store.currencyOf(e.toAccountId))} '
                    'received'
              : '${formatMoney(e.amount, store.currencyOf(e.accountId))} sent',
      ] else if (transfer)
        '$account to $to'
      else ...[
        if (e.note.isNotEmpty) ?category,
        if (original != null)
          '${store.account(original.accountId)?.name} to '
              '${store.account(original.toAccountId)?.name}'
        else if (seenFrom == null)
          account,
      ],
      for (final id in e.tagIds) '#${store.tag(id)?.name ?? ''}',
    ].join(', ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          spacing: 12,
          children: [
            CategoryBadge(transfer ? null : e.categoryId),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.note.isNotEmpty ? e.note : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.muted,
                    ),
                ],
              ),
            ),
            trailing ??
                FitAmount(
                  Text(
                    amount,
                    style: context.amount.copyWith(
                      color: colorOfType(context, e.type),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// A line that opens something, with an icon and a short summary.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.details,
    this.trailing,
    this.amount,
    this.ownPlace = true,
    required this.onTap,
  }) : assert(trailing == null || amount == null);

  final Widget leading;
  final String title;
  final String? subtitle;

  /// Shown in place of the subtitle, when that has more than one colour.
  final InlineSpan? details;
  final Widget? trailing;

  /// What stands at the end of the line. In large text it goes below the name,
  /// which would else be left with room for a few letters.
  final Widget? amount;

  /// Whether it makes its own place for a screen reader, which would else take
  /// the whole panel. Not needed where the list around it already does.
  final bool ownPlace;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: ownPlace,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          spacing: 12,
          children: [
            leading,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (details != null)
                      Text.rich(details!, style: context.muted)
                    else if (subtitle != null)
                      Text(subtitle!, style: context.muted),
                    if (amount != null && context.isLargeText)
                      FittedBox(fit: BoxFit.scaleDown, child: amount),
                  ],
                ),
              ),
            ),
            if (trailing != null)
              FitAmount(trailing!)
            else if (amount != null) ...[
              if (!context.isLargeText) FitAmount(amount!),
            ] else
              MagIcon('right', color: context.colors.mute),
          ],
        ),
      ),
    ),
  );
}

/// A name with a few words about it below.
class TwoLines extends StatelessWidget {
  const TwoLines(this.title, this.about, {super.key});

  final String title, about;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        Text(about, style: context.muted),
      ],
    ),
  );
}

/// A line in a panel that turns something on or off.
class SwitchRow extends StatelessWidget {
  const SwitchRow(
    this.title,
    this.about, {
    super.key,
    this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title, about;
  final String? icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    horizontalTitleGap: 12,
    minLeadingWidth: 24,
    secondary: icon == null ? null : MagIcon(icon!),
    title: TwoLines(title, about),
    value: value,
    onChanged: onChanged,
  );
}

/// Said in place of a list that has nothing in it.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.title, this.text, {super.key, this.icon});

  final String title;
  final String text;
  final String? icon;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
    gap: 4,
    children: [
      if (icon case final icon?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: MagIcon(
              icon,
              size: 44,
              weight: 1.1,
              color: context.colors.link,
            ),
          ),
        ),
      Text(title, textAlign: TextAlign.center, style: context.title),
      Text(text, textAlign: TextAlign.center, style: context.muted),
    ],
  );
}

/// Opens a panel in the middle of the screen. It stays clear of the keyboard.
Future<T?> showPanel<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  builder: (context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    // A long name in large text leaves no room for the rest.
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.title.copyWith(fontSize: 18),
                  ),
                ),
                // Up to the edge of the panel, so that the cross itself ends
                // where the text and buttons below it do.
                IconTap(
                  'close',
                  'Close',
                  () => Navigator.pop(context),
                  alignment: const Alignment(0.34, 0),
                ),
              ],
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: builder(context),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

/// Asks before something that cannot be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        // A second press must not close the screen behind the question.
        void answer(bool yes) {
          if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, yes);
        }

        return AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => answer(false),
              child: const Text('Cancel'),
            ),
            TextButton(onPressed: () => answer(true), child: Text(action)),
          ],
        );
      },
    ) ??
    false;

/// A short message at the bottom, with Undo when [onUndo] is given. It leaves
/// [above] pixels free below it.
void say(
  ScaffoldMessengerState messenger,
  String text, {
  VoidCallback? onUndo,
  double above = 0,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 5),
        persist: false,
        margin: EdgeInsets.fromLTRB(16, 0, 16, 10 + above),
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
}

/// `Bank is archived`, or `Bank and Card are archived`.
String archivedText(List<AccountRow> accounts) =>
    '${accounts.map((a) => a.name).join(accounts.length > 2 ? ', ' : ' and ')} '
    '${accounts.length == 1 ? 'is' : 'are'} archived';

/// What the button says that takes [accounts] out of the archive.
String useAgainText(List<AccountRow> accounts) => switch (accounts) {
  [final a] => 'Use ${a.name} again',
  [_, _] => 'Use both again',
  _ => 'Use them again',
};

/// How large something is next to the largest, as a bar.
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: Container(
      height: 8,
      color: context.colors.bar,
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0.02, 1),
        child: Container(color: color),
      ),
    ),
  );
}
