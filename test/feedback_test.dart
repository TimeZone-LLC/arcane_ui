import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:test/test.dart';

import 'nested.dart';

void main() {
  test('Win95 alerts show message box drawings at twice their grid', () {
    for (final ColorVariant color in ColorVariant.values) {
      final AlertFace face = AlertFace.resolve(
        ArcaneTheme.win95,
        AlertBody(ArcaneAlert(color: color, title: 'Published'), null),
      )!;
      final ArcaneGlyph glyph = face.glyph as ArcaneGlyph;
      expect(glyph.size.pixels, 2 * PixelIcon.side);
      expect(PixelIcon.of(ArcaneTheme.win95, glyph.codepoint), isNotNull);
    }
  });

  test('the mark of an alert never stands above its panel', () {
    for (final ArcaneTheme preset in ArcaneTheme.presets) {
      final ArcaneTheme small = ArcaneTheme(
        preset.name,
        columns: ArcaneTheme.grid,
        controls: preset.controls,
        colors: preset.colors,
        bodySize: 13,
      );
      final AlertFace face = AlertFace.resolve(
        small,
        const AlertBody(ArcaneAlert.info(title: 'Saved'), null),
      )!;
      expect(face.markTop, greaterThanOrEqualTo(0), reason: preset.name);
    }
  });

  test(
    'keyboard shortcuts retain literal plus keys and readable separators',
    () {
      expect(const ArcaneKbd('Escape').parts, ['Escape']);
      final shortcut = ArcaneKbd.shortcut(' Ctrl + Shift + P ');
      expect(shortcut.parts, ['Ctrl', 'Shift', 'P']);
      expect(shortcut.label, 'Ctrl + Shift + P');
      expect(ArcaneKbd.shortcut('Ctrl++').parts, ['Ctrl', '+']);
      expect(ArcaneKbd.shortcut('+').parts, ['+']);
      expect(const ArcaneKbd.combo(['G', 'H'], separator: '').label, 'G H');
      expect(
        const ArcaneKbd.combo(['G', 'H'], separator: 'then').label,
        'G then H',
      );
      expect(const ArcaneSpinner().diameter, 24);
      expect(const ArcaneLoadingSpinner().label, 'Loading');
    },
  );

  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('field message references stay ordered and omit empty errors', () {
    const empty = ArcaneFieldError('   ');
    const errors = ArcaneFieldError.list(['Short', '', 'Short', 'Required']);
    const help = ArcaneFieldDescription('Use a short name.');
    const extra = ArcaneFieldDescription('Help', id: 'hint');
    const group = ArcaneFormField(
      controlId: 'review',
      children: [
        ArcaneFieldLabel('Review', required: true),
        ArcaneFieldContent(
          children: [
            TextInput(),
            empty,
            help,
            errors,
            extra,
            ArcaneFieldError('Check'),
          ],
        ),
      ],
    );
    final scope = group.scope('generated');
    expect(
      scope.describedBy,
      'review-description review-error hint review-error-2',
    );
    expect(scope.idOf(empty), isNull);
    expect(scope.idOf(errors), 'review-error');
    expect(scope.hint, 'Use a short name.\nShort\nRequired\nHelp\nCheck');
    expect(scope.invalid, isTrue);
    expect(scope.label!.required, isTrue);
    final clean = const ArcaneFormField(children: [empty]).scope('generated');
    expect(clean.invalid, isFalse);
    expect(clean.describedBy, isNull);
  });

  test('dismissing an alert persists until the message changes', () {
    var calls = 0;
    ArcaneAlert notice(String message) => ArcaneAlert.warning(
      message: message,
      dismissible: true,
      onDismiss: () => calls++,
    );
    final binding = StateBinding(
      notice('First'),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final body = binding.build() as AlertBody;
    expect(body.alert.urgent, isTrue);
    body.dismiss!();
    body.dismiss!();
    binding.update(notice('First'));
    expect(calls, 1);
    expect(binding.build(), isA<SizedBox>());
    binding.update(notice('Second'));
    expect((binding.build() as AlertBody).alert.message, 'Second');
  });

  test(
    'default feedback text meets contrast targets across theme preferences',
    () {
      for (final theme in ArcaneTheme.presets) {
        for (final p in [
          theme.colors,
          theme.darkColors,
          theme.highContrastColors,
        ]) {
          for (final color in ColorVariant.values) {
            for (final variant in AlertStyle.values) {
              final colors = ArcaneAlert(
                color: color,
                variant: variant,
              ).resolve(p);
              expect(
                contrastRatio(colors.label, colors.background),
                greaterThanOrEqualTo(4.5),
                reason: '${theme.name} $color $variant',
              );
              expect(
                contrastRatio(colors.mark, colors.background),
                greaterThanOrEqualTo(4.5),
              );
            }
          }
          for (final variant in BadgeVariant.values) {
            for (final status in StatusType.values) {
              final badge = ArcaneStatusBadge(
                label: 'Ready',
                variant: variant,
                status: status,
              );
              final colors = badge.resolve(p);
              expect(
                contrastRatio(colors.label, colors.background),
                greaterThanOrEqualTo(4.5),
              );
              if (badge.hasDot) {
                expect(
                  contrastRatio(colors.mark, colors.background),
                  greaterThanOrEqualTo(3),
                );
              }
            }
          }
        }
      }
      expect(
        ArcaneStatusBadge.success('Done', icon: ArcaneIcon.check()).hasDot,
        isFalse,
      );
      expect(const ArcaneStatusBadge.infoSolid('Sync').hasDot, isFalse);
    },
  );

  test('a destructive decision has a safe first action and resolves once', () {
    final log = <String>[];
    final prompt = ArcaneConfirmDialog(
      title: 'Remove note?',
      message: 'The note will be deleted.',
      destructive: true,
      onConfirm: () => log.add('yes'),
      onCancel: () => log.add('no'),
    ).build(context);
    final binding = StateBinding(
      prompt as StatefulWidget,
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final dialog = binding.build() as ArcaneDialog;
    final actions = dialog.actions!.cast<Button>();
    expect(actions.first.label, 'Cancel');
    expect(actions.last.variant, ButtonVariant.destructive);
    actions.first.onPressed!();
    actions.last.onPressed!();
    dialog.onClose!();
    expect(log, ['no']);
    expect((binding.build() as ArcaneDialog).isOpen, isFalse);
  });
  test('empty states keep both recovery actions and support every layout', () {
    const retry = Button(label: 'Retry');
    const cancel = Button(label: 'Cancel');
    final error = ArcaneEmptyState.error(
      action: retry,
      secondaryAction: cancel,
      variant: EmptyStateStyle.card,
    ).build(context) as Card;
    final actions = nested(error, context).whereType<Wrap>().single;
    expect(actions.children, [retry, cancel]);
    expect(ArcaneEmptyState.noData().build(context), isA<Padding>());
    // Only the ShadCN card centers its content in a taller row.
    for (final (ArcaneTheme theme, EmptyStateStyle variant, int centers) in [
      (ArcaneTheme.shadcn, EmptyStateStyle.centered, 0),
      (ArcaneTheme.shadcn, EmptyStateStyle.card, 1),
      (ArcaneTheme.win95, EmptyStateStyle.card, 0),
      (ArcaneTheme.neon, EmptyStateStyle.card, 0),
    ]) {
      final BuildContext themed = BuildContext(
        (Type type) => type == Theme ? Theme(data: theme, child: retry) : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      expect(
        nested(
          ArcaneEmptyState.noData(variant: variant).build(themed),
          themed,
        ).whereType<Center>(),
        hasLength(centers),
        reason: '${theme.name} $variant',
      );
    }
    expect(
      nested(
        ArcaneEmptyState.offline(variant: EmptyStateStyle.compact)
            .build(context),
        context,
      ).whereType<Column>().single.crossAxisAlignment,
      CrossAxisAlignment.start,
    );
    expect(ArcaneEmptyState.noResults().icon!.name, 'search');
  });
}
