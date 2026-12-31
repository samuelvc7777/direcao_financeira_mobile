import 'package:flutter/material.dart';
import 'package:get/get.dart';

Future<bool?> showAccessibilityConsent() {
  return Get.dialog<bool>(
    AlertDialog(
      title: const Text('Acessibilidade para o Semáforo'),
      scrollable: true,
      content: const Text(
        'O Semáforo usa o serviço de Acessibilidade do Android para '
        'identificar ofertas de corrida enquanto você usa os apps '
        'selecionados, como Uber Driver, 99, MoveSJ e MeLevaSJ. '
        'Se você selecionar o Google Fotos, o serviço também pode ler '
        'imagens de ofertas abertas nele.\n\n'
        'O serviço lê textos da tela e pode fazer capturas temporárias '
        'para reconhecer informações da oferta, como valor, distância, '
        'tempo, endereços e nome do passageiro, quando exibidos. '
        'O app usa esses dados para calcular e mostrar se a oferta '
        'compensa e para registrar corridas no histórico. '
        'Os dados das corridas registradas podem ser enviados aos '
        'servidores do Direção Financeira para salvar o histórico.\n\n'
        'Se concordar, continue para ativar o serviço no Android. '
        'Você pode desligá-lo nas configurações de acessibilidade.',
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Agora não'),
        ),
        FilledButton(
          onPressed: () => Get.back(result: true),
          child: const Text('Concordar e continuar'),
        ),
      ],
    ),
    barrierDismissible: true,
  );
}
