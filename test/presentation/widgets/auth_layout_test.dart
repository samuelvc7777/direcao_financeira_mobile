import 'package:direcao_financeira_mobile/app/core/theme/app_theme.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/login/widgets/login_header.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/register/widgets/register_header.dart';
import 'package:direcao_financeira_mobile/app/presentation/widgets/auth_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final header in const [LoginHeader(), RegisterHeader()]) {
    testWidgets('${header.runtimeType} mantém o campo ao girar com teclado', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(768, 1024);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AuthLayout(header: header, form: const TextField()),
          ),
        ),
      );
      final field = find.byType(TextField);
      final heading = find.byWidget(header);
      expect(
        tester.getTopLeft(field).dy,
        greaterThan(tester.getBottomLeft(heading).dy),
      );
      await tester.enterText(field, 'nome@exemplo.com');
      tester.view.physicalSize = const Size(1024, 600);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(field).dx,
        greaterThan(tester.getTopRight(heading).dx),
      );
      expect(find.text('nome@exemplo.com'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });
  }
}
