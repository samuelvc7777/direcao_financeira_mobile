# Capi no Direção Financeira

A voz e a atuação são combinadas no Flutter. Para ouvir a sequência completa, abra [Narracao-Capi.mp3](Narracao-Capi.mp3). O app carrega cada etapa separadamente em `assets/audio/capi` e exibe a prancheta `Capi - Direção Financeira` de `assets/animations/capi.riv`.

## Como trocar uma fala

1. Substitua o MP3 da etapa. Prefira voz limpa, sem música, com uma pequena pausa no início e no fim. Confira nomes, valores e termos como GPS, Gerenciar e Semáforo.
2. Instale NumPy no ambiente Python e disponibilize FFmpeg e [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync) no PATH.
3. Na raiz do projeto, execute `python tool/capi_sync.py assets/audio/capi/f_welcome.mp3`, substituindo o caminho pela fala alterada. Inclua o MP3 e o BIN juntos na entrega.
4. Confira a fala no aparelho, incluindo a navegação rápida entre etapas, pausa em segundo plano, opção de silenciar e redução de movimento do sistema.

A abertura usa intro0, intro1, intro2, areas e setup. O último arquivo reúne a introdução de custos e a lista de orientações. A Jornada usa o prefixo j_ e Finanças usa f_, seguidos do nome da etapa no enum Dart. As falas são locuções adaptadas, com valores e siglas por extenso. O arquivo completo é apenas para audição e precisa ser remontado quando a locução mudar.

## Como a animação funciona

O [projeto Rive](https://editor.rive.app/file/ccapi-di/2831771) é a fonte da personagem. Exporte o arquivo para `assets/animations/capi.riv` e mantenha as animações Respirar, AbrirBoca, FormatoBoca, Piscar, Olhar, Gesto e Enfase. O controlador em `capi_painter.dart` aplica as poses dessas animações à prancheta. Atualize também `assets/animations/capi.png` com um quadro transparente de fundo, em 452 × 516 px. Esse quadro aparece durante a carga ou se a prancheta não puder ser exibida.

O [Rhubarb](https://github.com/DanielSWolf/rhubarb-lip-sync#recognizers) usa o modo fonético. Os nove códigos de boca são aproximados em duas dimensões, abertura e largura. Cada quadro de 20 ms no BIN tem três bytes de 0 a 255, correspondentes a abertura, largura e ênfase. A posição do player seleciona o quadro. A transição entre formas é suavizada no desenho.

A [referência de visemas da Adobe](https://helpx.adobe.com/adobe-character-animator/desktop/behaviors/learn-more-about-behaviors/body-directly-controlled.html) orienta o fechamento dos lábios. O [artigo de Shawn Kelly](https://www.animationmentor.com/blog/blink-for-a-reason-acting-advice-from-ilm-lead-animator-shawn-kelly/) orienta as piscadas em pausas. O olhar antecipa o gesto e a inclinação acompanha a posição vertical do destaque.
